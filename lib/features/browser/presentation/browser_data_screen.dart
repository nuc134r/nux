import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/widgets/nux_menu.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/l10n.dart';
import '../data/browser_repository.dart';
import '../data/trusted_certificates.dart';
import '../domain/address.dart';
import 'browser_dialogs.dart';
import 'browser_tab.dart';

/// The in-app browser's bookmarks (open, edit) and saved logins (copy the password, delete).
class BrowserDataScreen extends ConsumerWidget {
  const BrowserDataScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bookmarks = ref.watch(webBookmarksProvider).value ?? const <WebBookmark>[];
    final logins = ref.watch(webLoginsProvider).value ?? const <WebLogin>[];
    final trustedSites = ref.watch(trustedSitesProvider);
    final hint = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.browserData)),
      bottomNavigationBar: AddBar(
        label: l10n.addBookmark,
        onPressed: () => editBookmark(context, url: 'http://localhost:'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Island(
            title: l10n.bookmarks,
            children: [
              if (bookmarks.isEmpty) ListTile(title: Text(l10n.noBookmarksYet), subtitle: Text(l10n.noBookmarksHint)),
              for (final b in bookmarks)
                Builder(
                  builder: (context) => ListTile(
                    leading: const Icon(Icons.bookmark_border),
                    title: Text(b.name),
                    subtitle: Text(b.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () => showNuxMenu(
                      context,
                      beside: true,
                      (_) => [
                        NuxMenuAction(
                          icon: Icons.public,
                          label: l10n.openInBrowserTab,
                          onSelected: () {
                            openBrowserTab(context, b.url);
                            Navigator.of(context).popUntil((r) => r.isFirst);
                          },
                        ),
                        NuxMenuAction(
                          icon: Icons.edit_outlined,
                          label: l10n.edit,
                          onSelected: () => editBookmark(context, bookmark: b),
                        ),
                        const NuxMenuDivider(),
                        NuxMenuAction(
                          icon: Icons.delete_outline,
                          label: l10n.delete,
                          onSelected: () async {
                            await ref.read(webBookmarkRepositoryProvider).delete(b.id);
                            if (context.mounted) showSnack(context, l10n.deleted(b.name));
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Island(
            title: l10n.savedLogins,
            children: [
              if (logins.isEmpty) ListTile(title: Text(l10n.noSavedLogins, style: hint)),
              for (final login in logins)
                Builder(
                  builder: (context) {
                    final site = originLabel(login.origin);
                    final user = login.username.isEmpty ? l10n.noUsername : login.username;
                    return ListTile(
                      leading: Icon(login.httpAuth ? Icons.lock_outline : Icons.password),
                      title: Text(user),
                      subtitle: Text(
                        [
                          site,
                          if (login.httpAuth) login.realm.isEmpty ? l10n.httpAuth : '${l10n.httpAuth}: ${login.realm}',
                        ].join(' · '),
                      ),
                      onTap: () => showNuxMenu(
                        context,
                        beside: true,
                        (_) => [
                          NuxMenuAction(
                            icon: Icons.copy,
                            label: l10n.copyPassword,
                            onSelected: () async {
                              final p = await ref.read(webLoginRepositoryProvider).password(login.id);
                              if (p == null) return;
                              await Clipboard.setData(ClipboardData(text: p));
                              if (context.mounted) showSnack(context, l10n.copied);
                            },
                          ),
                          const NuxMenuDivider(),
                          NuxMenuAction(
                            icon: Icons.delete_outline,
                            label: l10n.delete,
                            onSelected: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text(l10n.deleteLoginTitle(user, site)),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: Text(l10n.cancel),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: Text(l10n.delete),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) await ref.read(webLoginRepositoryProvider).delete(login.id);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
          if (trustedSites.isNotEmpty)
            Island(
              title: l10n.trustedCertificates,
              children: [
                for (final site in trustedSites)
                  Builder(
                    builder: (context) => ListTile(
                      leading: const Icon(Icons.gpp_maybe_outlined),
                      title: Text(originLabel(site)),
                      onTap: () => showNuxMenu(
                        context,
                        beside: true,
                        (_) => [
                          NuxMenuAction(
                            icon: Icons.delete_outline,
                            label: l10n.forget,
                            onSelected: () => ref.read(trustedCertificatesProvider).forget(site),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
