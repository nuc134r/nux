import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/l10n.dart';
import '../data/browser_repository.dart';

/// Dialogs that use the whole width of the screen (addresses are long).
const _wideInsets = EdgeInsets.symmetric(horizontal: 12, vertical: 24);

/// Asks for an address (or words to search), with the bookmarks below to pick from; null when cancelled.
Future<String?> askAddress(BuildContext context, {String initial = ''}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (context) => _AddressDialog(initial: initial),
  );
  return result == null || result.trim().isEmpty ? null : result;
}

class _AddressDialog extends ConsumerStatefulWidget {
  const _AddressDialog({required this.initial});

  final String initial;

  @override
  ConsumerState<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends ConsumerState<_AddressDialog> {
  late final _text = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = ref.watch(webBookmarksProvider).value ?? const <WebBookmark>[];
    return AlertDialog(
      insetPadding: _wideInsets,
      title: Text(l10n.browser),
      content: SizedBox(
        width: double.maxFinite,
        child: ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, value, _) {
            // The current address (as it was) shows every bookmark; typing narrows them down.
            final query = value.text == widget.initial ? '' : value.text.trim().toLowerCase();
            final bookmarks = [
              for (final b in all)
                if (query.isEmpty || b.name.toLowerCase().contains(query) || b.url.toLowerCase().contains(query)) b,
            ];
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _text,
                  autofocus: true,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  decoration: InputDecoration(
                    hintText: l10n.addressHint,
                    prefixIcon: const Icon(Icons.public, size: 18),
                  ),
                  onSubmitted: (v) => Navigator.pop(context, v),
                ),
                if (bookmarks.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final b in bookmarks)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.bookmark_border),
                            title: Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(b.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () => Navigator.pop(context, b.url),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(l10n.open)),
      ],
    );
  }
}

/// Adds a bookmark ([name], [url] prefilled) or edits [bookmark]: name and address.
Future<void> editBookmark(BuildContext context, {WebBookmark? bookmark, String name = '', String url = ''}) async {
  final l10n = context.l10n;
  final repo = ProviderScope.containerOf(context, listen: false).read(webBookmarkRepositoryProvider);
  final nameText = TextEditingController(text: bookmark?.name ?? name);
  final urlText = TextEditingController(text: bookmark?.url ?? url);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      insetPadding: _wideInsets,
      title: Text(bookmark == null ? l10n.addBookmark : l10n.editBookmark),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameText,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.nameField),
            ),
            TextField(
              controller: urlText,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: l10n.urlField),
              onSubmitted: (_) => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
      actions: [
        if (bookmark != null)
          TextButton(
            onPressed: () async {
              await repo.delete(bookmark.id);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(l10n.delete),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.save)),
      ],
    ),
  );
  final newUrl = urlText.text.trim();
  final newName = nameText.text.trim().isEmpty ? newUrl : nameText.text.trim();
  if (ok != true || newUrl.isEmpty) return;
  if (bookmark == null) {
    await repo.add(newName, newUrl);
    if (context.mounted) showSnack(context, l10n.bookmarkAdded);
  } else {
    await repo.update(bookmark.id, name: newName, url: newUrl);
  }
}

typedef HttpLoginAnswer = ({String username, String password, bool remember});

/// Asks for the username and password a site's HTTP authentication wants.
class HttpLoginDialog extends StatefulWidget {
  const HttpLoginDialog({super.key, required this.site, this.realm = '', this.username = '', this.wrong = false});

  final String site;
  final String realm;
  final String username;

  /// The last answer was not accepted.
  final bool wrong;

  @override
  State<HttpLoginDialog> createState() => _HttpLoginDialogState();
}

class _HttpLoginDialogState extends State<HttpLoginDialog> {
  late final _user = TextEditingController(text: widget.username);
  final _password = TextEditingController();
  bool _remember = true;
  bool _visible = false;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, (username: _user.text, password: _password.text, remember: _remember));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.httpAuthTitle(widget.site)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.realm.isNotEmpty) Text(widget.realm, style: Theme.of(context).textTheme.bodySmall),
          if (widget.wrong)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.httpAuthWrong, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          TextField(
            controller: _user,
            autofocus: widget.username.isEmpty,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: l10n.usernameField),
          ),
          TextField(
            controller: _password,
            autofocus: widget.username.isNotEmpty,
            obscureText: !_visible,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: l10n.password,
              suffixIcon: IconButton(
                tooltip: _visible ? l10n.hide : l10n.show,
                icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _visible = !_visible),
              ),
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _remember,
            onChanged: (v) => setState(() => _remember = v ?? false),
            title: Text(l10n.rememberLogin),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.signIn)),
      ],
    );
  }
}

/// Asks whether to trust a certificate nothing vouches for; true to trust it (and remember it, when
/// there is a [fingerprint]).
class CertificateDialog extends StatelessWidget {
  const CertificateDialog({super.key, required this.site, required this.problem, this.fingerprint});

  final String site;

  /// What is wrong with it (from the web view).
  final String problem;
  final String? fingerprint;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      insetPadding: _wideInsets,
      icon: Icon(Icons.gpp_maybe_outlined, color: theme.colorScheme.error),
      title: Text(l10n.certUntrustedTitle(site)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(problem, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(l10n.certUntrustedBody),
            if (fingerprint != null) ...[
              const SizedBox(height: 12),
              Text(l10n.certFingerprint, style: theme.textTheme.labelMedium),
              SelectableText(fingerprint!, style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(fingerprint == null ? l10n.continueAction : l10n.trustCertificate),
        ),
      ],
    );
  }
}
