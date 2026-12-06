import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tab_switcher/tab_switcher.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../app/router.dart';
import '../../../core/db/database.dart';
import '../../../core/log/log.dart';
import '../../../core/widgets/nux_menu.dart';
import '../../../l10n/l10n.dart';
import '../../workspace/data/tab_factory.dart';
import '../../workspace/data/workspace.dart';
import '../../workspace/domain/nux_tab.dart';
import '../data/browser_repository.dart';
import '../data/trusted_certificates.dart';
import '../domain/address.dart';
import '../domain/login_script.dart';
import 'browser_dialogs.dart';

/// A web page in a tab: the page, and Back / Forward / Reload, bookmarks and saved logins in ⋮; the
/// address is edited from the header. Mostly for what nux forwards to `localhost`, but any site works.
/// The page (with its history) lives in the tab object.
///
/// Logins: a sent login form is offered for saving (a snackbar), and saved logins fill the page's login
/// form when it shows up; HTTP authentication asks with a dialog and can remember too.
class BrowserTab extends NuxTab {
  BrowserTab(this._ref, {required this._url, String? id}) : id = id ?? 'browser:${newId()}';

  static const kindName = 'browser';

  final Ref _ref;

  @override
  final String id;

  String _url;
  String? _title;

  /// Loading progress (0–100). Its own notifier: only the progress bar follows it, not the tab (whose
  /// changes rebuild the tab strip and save the session).
  final progress = ValueNotifier(100);

  /// The page's widget, while it is shown (for snackbars and dialogs).
  BuildContext? _viewContext;

  /// HTTP authentications answered on this page load (`origin|realm`): asked again means wrong.
  final _authAnswered = <String>{};

  /// A login the snackbar offers to save (not offered twice).
  String? _offered;

  /// Why the page could not be opened (shown instead of a blank page); null while it loads or shows.
  WebResourceError? loadError;

  /// An address typed without `https://` that became https: opened over http if https does not answer.
  String? _httpFallback;

  /// Certificate questions being asked (by fingerprint): a page's many requests ask only once.
  final _asking = <String, Future<bool>>{};

  /// Null where web views do not exist (tests, desktop for now).
  late final WebViewController? controller = WebViewPlatform.instance == null ? null : _create();

  WebLoginRepository get _logins => _ref.read(webLoginRepositoryProvider);

  WebViewController _create() {
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(loginChannel, onMessageReceived: (m) => _typedLogin(m.message))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (!_disposed) progress.value = p;
          },
          onPageStarted: (_) {
            if (loadError == null) return;
            loadError = null;
            notifyListeners();
          },
          onWebResourceError: _loadFailed,
          onSslAuthError: _certificateError,
          onUrlChange: (change) {
            if (change.url != null) _setPage(url: change.url!);
          },
          onPageFinished: (url) async {
            if (_disposed) return;
            progress.value = 100;
            _authAnswered.clear();
            _setPage(url: url, title: await controller?.getTitle());
            await _runLoginScript(url);
          },
          onHttpAuthRequest: _httpAuth,
        ),
      );
    if (_url.isNotEmpty) c.loadRequest(Uri.parse(_url));
    return c;
  }

  String get url => _url;

  /// Notifies only when the address or the title really changed (pages report the same ones often).
  void _setPage({required String url, String? title}) {
    final changed = url != _url || (title != null && title != _title);
    _url = url;
    if (title != null) _title = title;
    if (changed) notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    progress.dispose();
    super.dispose();
  }

  void go(String typed) {
    final uri = addressToUri(typed);
    _httpFallback = uri.scheme == 'https' && !typed.trim().toLowerCase().startsWith('https:') ? '$uri' : null;
    loadError = null;
    _url = '$uri';
    _title = null;
    controller?.loadRequest(uri);
    notifyListeners();
  }

  void reload() {
    loadError = null;
    notifyListeners();
    if (_url.isNotEmpty) controller?.loadRequest(Uri.parse(_url));
  }

  void _loadFailed(WebResourceError error) {
    if (error.isForMainFrame == false) return;
    final failed = error.url ?? _url;
    // Typed without a scheme: plenty of local sites speak only http.
    final fallback = _httpFallback;
    if (fallback != null && failed.startsWith(fallback) && error.errorType != WebResourceErrorType.hostLookup) {
      _httpFallback = null;
      _url = fallback.replaceFirst('https:', 'http:');
      controller?.loadRequest(Uri.parse(_url));
      notifyListeners();
      return;
    }
    _ref
        .read(logProvider)
        .i('browser', 'Page not opened (${error.errorType?.name ?? error.errorCode}): ${error.description}');
    _url = failed;
    loadError = error;
    if (!_disposed) progress.value = 100;
    notifyListeners();
  }

  /// A certificate nothing vouches for (self-signed, expired, another name): trusted ones go on, others
  /// are asked about.
  Future<void> _certificateError(SslAuthError error) async {
    final url = switch (error.platform) {
      final AndroidSslAuthError a => a.url,
      _ => _url,
    };
    final origin = webOrigin(url) ?? webOrigin(_url);
    final der = error.certificate?.data;
    if (origin == null) return error.cancel();
    final fingerprint = der == null ? null : certificateFingerprint(der);
    final trusted = _ref.read(trustedCertificatesProvider);
    if (fingerprint != null && await trusted.isTrusted(origin, fingerprint)) return error.proceed();
    final key = '$origin|$fingerprint';
    final ok = await (_asking[key] ??= _askCertificate(origin, fingerprint, error.platform.description));
    _asking.remove(key);
    if (!ok) return error.cancel();
    _httpFallback = null;
    await error.proceed();
  }

  Future<bool> _askCertificate(String origin, String? fingerprint, String description) async {
    final context = _viewContext ?? rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) =>
          CertificateDialog(site: originLabel(origin), problem: description, fingerprint: fingerprint),
    );
    if (ok == true && fingerprint != null) await _ref.read(trustedCertificatesProvider).trust(origin, fingerprint);
    return ok ?? false;
  }

  /// Watches the page's login forms; fills them with [login] (or the site's most recently used one).
  Future<void> _runLoginScript(String url, {WebLogin? login, bool force = false}) async {
    final c = controller;
    final origin = webOrigin(url);
    if (c == null) return;
    WebCredential? fill;
    if (origin != null) {
      try {
        login ??= (await _logins.find(origin)).firstOrNull;
        if (login != null) fill = await _logins.credential(login);
      } catch (e) {
        _ref.read(logProvider).w('browser', 'saved logins: $e');
      }
    }
    try {
      await c.runJavaScript(
        loginScript(
          origin: fill == null ? null : Uri.parse(url).origin,
          username: fill?.username,
          password: fill?.password,
          force: force,
        ),
      );
    } catch (e) {
      // Pages that forbid scripts (or are gone already).
      _ref.read(logProvider).d('browser', 'login script: $e');
    }
  }

  /// Fills the page's login form with [login] (from the menu: also over what is typed).
  Future<void> fillLogin(WebLogin login) async {
    await _runLoginScript(_url, login: login, force: true);
    await _logins.touch(login.id);
  }

  /// The page sent a login: offers to save it when it is new or its password changed.
  Future<void> _typedLogin(String message) async {
    final typed = parseLoginMessage(message);
    final origin = typed == null ? null : webOrigin(typed.url);
    if (typed == null || origin == null) return;
    final saved = (await _logins.find(origin)).where((l) => l.username == typed.username).firstOrNull;
    if (saved != null) {
      if (await _logins.password(saved.id) == typed.password) return _logins.touch(saved.id);
    }
    final key = '$origin|${typed.username}|${typed.password}';
    final context = _viewContext;
    if (key == _offered || context == null || !context.mounted) return;
    _offered = key;
    final l10n = context.l10n;
    final site = originLabel(origin);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          content: Text(
            saved == null
                ? l10n.saveLoginQuestion(site)
                : l10n.updateLoginQuestion(typed.username.isEmpty ? l10n.noUsername : typed.username, site),
          ),
          action: SnackBarAction(
            label: saved == null ? l10n.save : l10n.update,
            onPressed: () async {
              await _logins.save(origin, typed.username, typed.password);
              messenger.showSnackBar(SnackBar(content: Text(l10n.loginSaved)));
            },
          ),
        ),
      );
  }

  /// HTTP authentication: the saved login first, then (or when it was wrong) a dialog.
  Future<void> _httpAuth(HttpAuthRequest request) async {
    final page = Uri.tryParse(_url);
    final origin =
        (page != null && page.host == request.host ? webOrigin(_url) : null) ?? webOrigin('http://${request.host}')!;
    final realm = request.realm ?? '';
    final key = '$origin|$realm';
    final retry = !_authAnswered.add(key);
    final saved = (await _logins.find(origin, httpAuth: true, realm: realm)).firstOrNull;
    final savedCredential = saved == null ? null : await _logins.credential(saved);
    if (!retry && savedCredential != null) {
      await _logins.touch(saved!.id);
      return request.onProceed(WebViewCredential(user: savedCredential.username, password: savedCredential.password));
    }
    final context = _viewContext ?? rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return request.onCancel();
    final answer = await showDialog<HttpLoginAnswer>(
      context: context,
      barrierDismissible: false,
      builder: (context) => HttpLoginDialog(
        site: originLabel(origin),
        realm: realm,
        username: savedCredential?.username ?? '',
        wrong: retry,
      ),
    );
    if (answer == null) return request.onCancel();
    if (answer.remember) await _logins.save(origin, answer.username, answer.password, httpAuth: true, realm: realm);
    request.onProceed(WebViewCredential(user: answer.username, password: answer.password));
  }

  @override
  String get kind => kindName;

  @override
  Map<String, Object?> get args => {'url': _url};

  @override
  String get title {
    if (_title != null && _title!.trim().isNotEmpty) return _title!;
    final host = Uri.tryParse(_url)?.host ?? '';
    return host.isEmpty ? currentL10n.value.browser : host;
  }

  @override
  String? get subtitle => _url.isEmpty ? null : _url;

  @override
  IconData get icon => Icons.public;

  @override
  void Function(BuildContext context)? get onHeaderTap => (context) async {
    final typed = await askAddress(context, initial: _url);
    if (typed != null) go(typed);
  };

  @override
  Widget buildContent(BuildContext context) => _BrowserView(tab: this);

  @override
  List<NuxMenuItem> menuEntries(BuildContext context) {
    final l10n = context.l10n;
    final c = controller;
    final container = ProviderScope.containerOf(context, listen: false);
    final bookmarks = container.read(webBookmarksProvider).value ?? const <WebBookmark>[];
    final bookmark = bookmarks.where((b) => b.url == _url).firstOrNull;
    final origin = webOrigin(_url);
    final logins = [
      for (final l in container.read(webLoginsProvider).value ?? const <WebLogin>[])
        if (!l.httpAuth && l.origin == origin) l,
    ];
    String userLabel(WebLogin l) => l.username.isEmpty ? l10n.noUsername : l.username;
    return [
      // Back, Forward and Reload on one line.
      NuxMenuIcons([
        NuxMenuIcon(icon: Icons.arrow_back, tooltip: l10n.goBack, enabled: c != null, onSelected: () => c?.goBack()),
        NuxMenuIcon(
          icon: Icons.arrow_forward,
          tooltip: l10n.goForward,
          enabled: c != null,
          onSelected: () => c?.goForward(),
        ),
        NuxMenuIcon(icon: Icons.refresh, tooltip: l10n.reloadPage, enabled: c != null, onSelected: reload),
      ]),
      const NuxMenuDivider(),
      if (bookmark == null)
        NuxMenuAction(
          icon: Icons.star_border,
          label: l10n.addBookmark,
          enabled: _url.isNotEmpty,
          onSelected: () => editBookmark(context, name: title, url: _url),
        )
      else
        NuxMenuAction(
          icon: Icons.star,
          label: l10n.editBookmark,
          hint: bookmark.name,
          onSelected: () => editBookmark(context, bookmark: bookmark),
        ),
      NuxMenuSubmenu(
        icon: Icons.bookmarks_outlined,
        label: l10n.bookmarks,
        items: [
          for (final b in bookmarks)
            NuxMenuAction(
              icon: Icons.bookmark_border,
              label: b.name,
              checked: b.url == _url,
              onSelected: () => go(b.url),
            ),
          if (bookmarks.isNotEmpty) const NuxMenuDivider(),
          NuxMenuAction(icon: Icons.tune, label: l10n.browserData, onSelected: () => context.push(Routes.browserData)),
        ],
      ),
      if (logins.length == 1)
        NuxMenuAction(
          icon: Icons.password,
          label: l10n.fillLogin,
          hint: userLabel(logins.single),
          enabled: c != null,
          onSelected: () => fillLogin(logins.single),
        )
      else if (logins.length > 1)
        NuxMenuSubmenu(
          icon: Icons.password,
          label: l10n.fillLogin,
          items: [
            for (final l in logins)
              NuxMenuAction(
                icon: Icons.person_outline,
                label: userLabel(l),
                enabled: c != null,
                onSelected: () => fillLogin(l),
              ),
          ],
        ),
      const NuxMenuDivider(),
      NuxMenuAction(
        icon: Icons.open_in_new,
        label: l10n.openInOtherApp,
        enabled: _url.isNotEmpty,
        onSelected: () => launchUrl(Uri.parse(_url), mode: LaunchMode.externalApplication),
      ),
      NuxMenuAction(
        icon: Icons.link,
        label: l10n.copyLink,
        enabled: _url.isNotEmpty,
        onSelected: () => Clipboard.setData(ClipboardData(text: _url)),
      ),
    ];
  }
}

class _BrowserView extends ConsumerStatefulWidget {
  const _BrowserView({required this.tab});

  final BrowserTab tab;

  @override
  ConsumerState<_BrowserView> createState() => _BrowserViewState();
}

class _BrowserViewState extends ConsumerState<_BrowserView> {
  @override
  void initState() {
    super.initState();
    widget.tab.addListener(_changed);
    widget.tab._viewContext = context;
  }

  @override
  void dispose() {
    widget.tab.removeListener(_changed);
    if (widget.tab._viewContext == context) widget.tab._viewContext = null;
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    // Loaded while a page is shown: the tab's menu reads them.
    ref.watch(webBookmarksProvider);
    ref.watch(webLoginsProvider);
    final l10n = context.l10n;
    final tab = widget.tab;
    final c = tab.controller;
    final active = TabSwitcher.isActive(context);
    return PopScope(
      // Back goes back in the page's history first.
      canPop: !active,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || c == null) return;
        if (await c.canGoBack()) await c.goBack();
      },
      child: Column(
        children: [
          SizedBox(
            height: 2,
            child: ValueListenableBuilder(
              valueListenable: tab.progress,
              builder: (context, p, _) =>
                  p < 100 ? LinearProgressIndicator(value: p / 100, minHeight: 2) : const SizedBox(),
            ),
          ),
          Expanded(
            child: switch ((c, tab.loadError)) {
              (null, _) => Center(child: Text(l10n.webViewUnavailable)),
              (_, final error?) => _LoadError(tab: tab, error: error),
              // Hidden (another tab in front, or the grid): the page steps out of the app, or every frame it
              // draws (an animation, a video) makes the whole app draw one. It keeps its page and history,
              // and Chromium pauses its animations while it is not shown.
              (final c?, null) when TabSwitcher.isVisible(context) => WebViewWidget(controller: c),
              (_?, null) => const SizedBox.expand(),
            },
          ),
        ],
      ),
    );
  }
}

/// Opens [url] in a new browser tab.
void openBrowserTab(BuildContext context, String url) {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(workspaceProvider).open(container.read(tabFactoryProvider).browser(url));
}

/// Why the page did not open, with Try again (and http for an https address).
class _LoadError extends StatelessWidget {
  const _LoadError({required this.tab, required this.error});

  final BrowserTab tab;
  final WebResourceError error;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final https = tab.url.startsWith('https:');
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(l10n.pageLoadFailed, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            SelectableText(tab.url, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(error.description, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (https)
                  OutlinedButton(
                    onPressed: () => tab.go(tab.url.replaceFirst('https:', 'http:')),
                    child: Text(l10n.openOverHttp),
                  ),
                FilledButton(onPressed: tab.reload, child: Text(l10n.tryAgain)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
