# Backlog

Decisions and rationale: [`docs/PLAN.md`](docs/PLAN.md).

## M0 — Bootstrap
- [x] `fvm use 3.47.9`, `flutter create --org io.nuc134r --project-name nux --platforms android,linux,windows`, minSdk 26
- [x] Pub workspace root; `packages/nux_backend` (`packages/tab_switcher` is created with the 2.0 port in M1)
- [x] Lints (garage2's `analysis_options.yaml`), gen-l10n en + ru, Material 3 theme + dark mode, JetBrains Mono
- [x] Drift DB skeleton + migration test harness; secure-storage wrapper; logger with redaction
- [x] `.gitignore` for keystores/keys; gitleaks in CI (`secrets.yml`, every push and PR, gates releases)
- [x] CI: `tests.yml`, `release.yml`, `release-notes.yml` ported from garage2; `tool/version.sh`, `tool/changelog.sh`
- [x] `docs/RELEASING.md` (no personal paths), CHANGELOG.md
- [x] In-app updates (port `features/updates`), beta channel toggle, `NUX_UPDATER` dart-define to disable
- [x] App icon pipeline (`icons/*.svg` → `tool/generate_icons.py`, as in garage2)
- [x] `CLAUDE.md` with commands and conventions
- [ ] Create the release keystore + `ANDROID_*` secrets, tag `v0.1.0` (owner)

## M1 — Tabs + SSH terminal
- [x] Create `packages/tab_switcher` in the workspace (rewritten as 2.0; ideas from 1.0.1 and lamp_studio's copy)
- [x] tab_switcher 2.0: Dart 3, M3, back closes the grid, wide-screen tab strip, header swipe with the body following
- [x] Live/parked tab lifecycle (`keepAlive`, `onParked`/`onResumed`, previews), session restore after restart
- [x] Tab menu (pin, close others, "another terminal on this host"), grid sections by group, undo close, unsaved-changes guard
- [x] Connections: host, port, user, keys in order, saved password, jump host (ProxyJump), group, colour tag, keep-alive
- [x] ~~Quick connect (`user@host:port`)~~ removed in 0.9.2 (add a host instead)
- [x] Identities screen (PLAN §14): generate Ed25519/ECDSA/RSA with passphrase and comment
- [x] Import OpenSSH / PEM / PKCS#8 (plain and PBES2) / PuTTY `.ppk` v2+v3 from file or clipboard
- [ ] Import from a share intent (another app's "Share" → nux)
- [x] Public key export: copy, share, QR, SHA256/MD5 fingerprints, randomart; guarded encrypted private export
- [x] "Install on server" (ssh-copy-id equivalent) and switch the connection to the key
- [x] Keys in secure storage, optional device unlock per key, "used by" list and delete warning, change passphrase
- [x] Key tests against ssh-keygen / openssl / puttygen (throwaway keys made at test time)
- [x] Known hosts: TOFU dialog with fingerprint, changed-key and new-key-type warnings, manage list
- [ ] Spike on a real mid-range phone: flterm vs xterm2 (htop, vim, tmux, emoji, CJK, 10 MB `cat`)
- [x] Terminal tab: flterm view, extra-keys bar with sticky Ctrl/Alt, font size setting, paste/copy all, URL links
- [x] Terminal: pinch to zoom, text size and line spacing from the menu and settings, tap shows the keyboard
- [x] Terminal: open file paths in an editor tab; [ ] volume keys as modifiers
- [ ] Move a tab to another group from its menu
- [x] Connection pool (shared per host, idle grace period), reconnect banner and "Enter to reconnect", keep-alive
- [x] SSH integration tests against a throwaway local sshd (TOFU, exec, pty, changed key, jump host)
- [x] Smoke test renders every route at phone and desktop widths; screenshot test (`tool/screenshots.sh`)

## M2 — SFTP + viewer
- [x] `FileSystem` port + SFTP and local (`dart:io`) implementations, one contract test for both
- [x] File browser tab: breadcrumbs, sort (folders first, natural order), hidden files, multi-select,
      rename/move/delete/chmod/new folder, bookmarks per host, back goes up, "Terminal here"
- [x] Transfers: upload/download queue with progress, cancel, resume after a drop; save as / share downloads
- [x] Downloading and uploading whole folders
- [x] Receive files shared from other apps (share intent → upload); share files out
- [x] Read-only code viewer (re_editor): ~45 highlighted languages, line numbers, folding, find, wrap
- [x] Large files load the first 512 KB with "Load all"; image, Markdown (rendered/source) and hex views

## M3 — SSH port forwarding
- [x] Rules: local (-L), remote (-R), dynamic SOCKS5 (-D), per connection, auto-start (schema v4)
- [x] Forwards run on the shared SSH pool in the main isolate (prompts keep working); reconnect with backoff
- [x] Android foreground service (`specialUse`) keeps the process alive; notification with count, traffic and "Stop all"
- [x] Forwardings under their host in the hosts tab (slide out, peek while running); compact editor with
  port suggestions; TCP+UDP in one forwarding (ZeroTier hosts)
- [x] Duplicate/conflicting ports refused when saving; clear errors for a taken port, a refused remote bind, ports < 1024
- [x] One foreground service for SSH sessions (terminals, SFTP) and forwards (`KeepAliveHub`), "Disconnect all"
- [x] Ask once to ignore battery optimisation (Termux-style); Settings → Background connections shows both permissions
- [ ] Setting to not keep sessions alive in the background
- [x] Keep sessions and forwards after nux is swiped out of recents, like Termux: one cached FlutterEngine
      (`NuxEngine.kt`) that the activity borrows and does not destroy; the service no longer stops with the task
- [ ] Device-test the cached engine: swipe away, reopen, notification tap, Disconnect all, low memory, updates
- [ ] Byte counters for SOCKS connections (dartssh2's SOCKS server only reports connections)

## M4 — ZeroTier (`zerotier_sockets` 2.0, own repo)
- [x] `hook/build.dart` + `native_toolchain_cmake` build libzt 1.8.10 from a pinned commit (android-arm64 and
      linux-x64 verified; Android output 16 KB aligned); local checkout via `hooks.user_defines.libzt_src`
- [x] Plain Dart package with native assets; `.aar`, plugin and `loader.dart` gone
- [x] ffigen 23 `@Native` bindings
- [ ] Optional prebuilt provider (release binaries with pinned sha256) to speed up builds
- [ ] CI matrix for the package (android ABIs, macOS, Windows); it runs `dart test` on Linux now
- [x] One shared adaptive poller for all sockets (an I/O isolate stays possible later)
- [ ] Node events from libzt's callback (its message is freed when the C callback returns, so the
      async `NativeCallable.listener` cannot read it; status is polled instead)
- [x] `ZeroTierServerSocket` (bind/listen/accept)
- [x] `ZeroTierDatagramSocket` (UDP sendto/recvfrom)
- [x] `dart test` on Linux (offline: identity, binding, errors); real traffic opt-in via `test/network_test.dart`
- [x] nux: ZeroTier screen (node on/off, node id, networks with status and addresses, start with nux)
- [x] nux: hosts reachable through a ZeroTier network (SSH over a ZeroTier TCP socket), schema v5
- [x] nux forwarding: ZeroTier TCP and **ZeroTier UDP** (local port ↔ ZeroTier address, no SSH)
- [ ] Inbound forwarding (ZeroTier peers reach a port on this device) and ZeroTier → SSH chains
- [ ] Publish zerotier_sockets 2.0 to pub.dev (nux pins a git commit until then)

## M5 — Editor + workspaces
- [x] Editing: edit mode in the viewer, save with remote-change detection (overwrite / discard mine), undo/redo, "•" in the tab title, close guard for unsaved changes
- [x] Workspace = host + folder with its own tabs (kept alive when switching); ☰ drawer on the tab overview with the
  workspace card, project tree and git status (Version control); Open as workspace from the file browser
- [x] Encoding (detect, reopen with, save with) and line endings (LF/CRLF/CR) in the editor
- [x] Edit mode: undo/redo, auto-indent, bracket pairs (re_editor), find and replace, go to line, editor key bar
- [x] Save as root (sudo, password through stdin)
- [x] Remote change detection (size/mtime) with a reload / overwrite / show-changes (line diff) choice
- [x] Quick open (fuzzy, `git ls-files` or `find`), search in files (`rg`, else `grep`, over exec) opening at the line
- [ ] Search: Dart fallback for the local backend; replace in files
- [x] Configurable extra keys (presets, custom layout, long-press alternates, hold to repeat) for terminal and editor
- [ ] Cursor ergonomics: keybar swipe, big handles

## M6 — Git
- [x] `GitRepo` over the host's commands (status, stage/unstage, diff, commit/amend, branches, fetch/pull/push)
- [x] Version control: stage/unstage files and single hunks; [ ] single lines
- [x] Diff viewer (unified or side by side), commit box with amend and sign-off
- [x] Branches: switch, create, rename, delete; tags (create, push); stash and stash list; stash/carry choice on switch
- [x] Fetch/pull with an explained divergence choice (rebase/merge), publish a new branch, push preview, force-with-lease
- [x] Log graph, commit details, blame
- [x] Conflict resolver (yours/theirs/both per block), continue/abort merge, rebase, cherry-pick, revert
- [x] "Equivalent git command" on every action (Command in the result snackbar)

## M7 — Backends
- [ ] Termux guided setup (install openssh, authorise nux key, start sshd, test)
- [x] Open text files from other apps (VIEW/EDIT content URIs) in the editor
- [ ] Local backend: app storage + SAF folders, local PTY (ptyx/pty2), git2dart (clone over HTTPS with token)
- [ ] Capability flags per backend so the UI hides what is unsupported

## M8 — LSP
- [ ] JSON-RPC client over an exec channel's stdio; server registry with `command -v` detection
- [ ] Diagnostics, hover, completion, definition, references, rename, format, code actions

## M3b — SOCKS5 proxies (outgoing)
- [x] SOCKS5 client (RFC 1928/1929): CONNECT with remote DNS, username/password, UDP ASSOCIATE; test server in `test/`
- [x] Proxies table (schema v9), password in `SecretStore`; per-host proxy (`Connections.proxyId`), never a direct fallback
- [x] ZeroTier through a proxy: `zerotier_sockets` `udpRelay` (libzt patch 0005), association kept by `ZeroTierProxyLink`
      (held while it is down); proxy choice and status on the ZeroTier screen
- [ ] Device-test ZeroTier over a real UDP-relaying SOCKS5 server (the CI sandbox has no UDP to the roots)
- [ ] ZeroTier over a TCP-only proxy (no UDP relay): would need ZeroTier's TCP relay protocol in libzt
- [ ] Merge `zerotier_sockets` branch `ccr-783143cb-q5j6gb` (patch 0005) and pin nux to the merged commit
- [ ] Proxy for in-app updates and the browser tab (WebView `ProxyController`)

## M3c — In-app browser: bookmarks and logins
- [x] Bookmarks (`WebBookmarks`, schema v10): tab ⋮, address dialog, forwarding menu (pages on its port), Settings screen
- [x] Saved form logins (`WebLogins`, password in `SecretStore` as `web:<id>`): injected script reports sent logins on
  the `NuxLogin` channel and fills forms (also late ones, via MutationObserver); keyed by `scheme://host:port`
- [x] HTTP authentication dialog with Remember
- [ ] Check on a device: Android autofill services (password managers) inside the web view

## M9 — Polish / research
- [x] New icons: nux wordmark (launcher, adaptive + themed), n (notification), from icons/*.svg
- [x] Web browser tab (PLAN §5): address bar, back/forward/reload, restore URL; [ ] downloads to transfers
- [x] "Open in browser tab" on local forwards; [ ] SOCKS (-D) forward as the WebView proxy (Android `ProxyController`)
- [ ] VS Code: `code-server`/`openvscode-server` through a forward in a WebView tab
- [ ] Tablet / desktop layouts, hardware keyboard shortcuts
- [ ] tree-sitter highlighting and outline
- [ ] Encrypted backup/restore of connections (secrets only with a passphrase)
- [ ] In-app SSH agent + agent forwarding; FIDO2 `sk-` keys; SSH certificates
- [ ] F-Droid: `NUX_UPDATER=false` flavour, build-from-source paths for all native libs, fastlane metadata

## Small usability fixes
- [x] empty tab switcher workspace actions: switch, close. remove keys and zerotier, put home in the same block as settings and actions 
- [x] when clicking text editor, after keyboard appears the selected line should scroll into view to be centered
- [x] when swiping keyboard space button to move cursor in the editor it sometimes deletes symbols
- [x] sudden crashes on opening connections right after opening the app (opening drawer/starting ssh sessions). no logs, might be related to the service
  (likely the service start being overwritten by an update; calls are now one at a time. How the last run ended is
  logged on the next start, so reopen this with that log line if it still happens)
- [x] home tab workspace list: show all lines of host + path
- [x] tab switcher tab longpress sheet: show full host + path as well
- [x] diff page font size configuration
- [x] tab reordering 

## Upstream issues / PRs (patched or worked around here; filing them lets us drop the patches)
Check each project's open issues and latest commits first: it may be fixed or reported already.
- [ ] **libzt** (zerotier/libzt) — issue + PR: `NodeService::sendEventToUser` copies ZeroTier's structs into
  smaller libzt ones without bounds: peers 64 paths → 16 (`ZT_MAX_PEER_NETWORK_PATHS` vs
  `ZTS_MAX_PEER_NETWORK_PATHS`), assigned addresses 32 → 16, routes 128 → 32; peers also by `memcpy` between
  different layouts (garbage `ifname` pointer). A peer with more than 16 paths overflows the heap (the random
  crashes, caught with `memory_guard` in `native_ss_to_zts_ss`). The PR is `zerotier_sockets`'
  `hook/patches/0001-event-copies-overflow.patch`. Pinned version: 1.8.10 (`a6f6886`).
- [ ] **libzt** — issue + PR: without an event handler, `NodeService::sendEventToUser` still builds every event
  (`zts_net_info_t` is ~19 KB: 1024 multicast slots) and `Events::enqueue` returns at once without freeing it: a leak
  of megabytes an hour. Patch 0004 returns before building when events are disabled.
- [ ] **libzt** — issue + PR: `getAllAssignedAddr` copies up to 32 addresses into a caller's 16-entry array, and
  `zts_core_query_*` read `_nets` without the lock unless the caller holds `zts_core_lock_obtain()` (whose lock
  order against `service_m` is the reverse of the getters'). Patch 0002 adds locked text queries instead.
- [ ] **libzt** — issue: `zts_net_get_name` (`NodeService::getNetworkName`) accepts only `len == 127`, not "at
  least"; the docs suggest any big enough buffer.
- [ ] **re_editor** (reqable/re-editor) — issue + PR: on Android/iOS a cursor moved in front of the IME prefix
  (space-bar swipe to the line start) is taken as Backspace and deletes a character (`_code_input.dart`: delete only
  when the prefix is gone). Small PR: `_CodeCursorBlinkController` sets its value after dispose (the 100 ms
  `Future.delayed`). Both are the `nux:` patches in `packages/re_editor`; drop the vendored copy once merged.
- [ ] **dartssh2** — issue (maybe PR): the default cipher order prefers AES-GCM, ~15–20× slower than
  ChaCha20-Poly1305 in its pure-Dart crypto (6 MB SFTP: 6.1 s vs 0.3 s, AOT, loopback); put ChaCha20 first or
  speed up GHASH. Also `_processPackets` decrypts a whole socket burst at once (its awaits only reach
  microtasks), blocking Flutter frames for hundreds of ms; yield every packet or ~32 KB. Worked around by
  `nuxSshAlgorithms` and `PacedSocket` (`lib/features/ssh/data/ssh_transport_tuning.dart`).
- [ ] **libghostty** (Dart bindings) — issue: `kittyImageMediumTempFile` is read as a string, but ghostty's header
  says the output type is `bool *`.
- [ ] **flterm** — optional PRs for our patches (line height, tap shows the keyboard, long press selects a word,
  multi-line paste as one paste; see `packages/flterm/README.md`) so the vendored copy can go.
- [ ] **go_router** — only with a minimal repro: in nux it gave every route a `NoTransitionPage` (its
  `isMaterialApp` check failed under `MaterialApp.router`); worked around with explicit `MaterialPage`s. Cause not
  pinned down, may be ours.

## Owner actions (outside this repo)
- [ ] Revoke the SSH key that `lamp_studio` commit `8fa47a2` hardcoded; rewrite or keep that repo private
- [ ] Remove the personal path from garage2 `docs/RELEASING.md`
- [ ] Create the nux release keystore and the four `ANDROID_*` secrets
