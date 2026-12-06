# Changelog

Each `## <version>` section becomes the GitHub release notes for that tag (tool/changelog.sh) and is
shown in the app under Settings → App version. Write for people using the app, not for developers.

## 0.13.3

- A web page that animates (or plays a video) in a browser tab no longer slows the whole app down while another tab is in front or the tab overview is open. Hidden pages now step out of the app until you come back to them (they keep their page and history), and their animations pause meanwhile.

## 0.13.2

- Smoother with browser tabs open, also in the background: a loading page no longer rebuilds the whole app (each step of its progress saved the open tabs, and every saved tab session made the app, terminals and editors redraw).

## 0.13.1

- In-app browser: sites with a self-signed (or expired, or wrong-name) certificate now ask whether to trust it instead of showing a blank page. A trusted certificate is remembered for that `host:port` until it changes; Settings → Bookmarks and logins lists the sites and can forget them.
- A page that cannot be opened shows why (with Try again, and "Open over http" for https addresses) instead of staying blank.
- An address typed without `https://` (e.g. `nas.example.com`) is opened over http when https does not answer.

## 0.13.0

- **Bookmarks** in the in-app browser: ⋮ → Bookmark this page, and ⋮ → Bookmarks to open one. The address dialog lists them too (typing narrows them down), and a forwarding's menu offers the bookmarked pages on its port, e.g. its `/admin/` page.
- **Saved logins** in the in-app browser: after you sign in on a page, a snackbar offers to save the login (or update its password). Next time the login form fills itself, also on pages that draw it later; ⋮ → Fill login picks another saved user. Each `host:port` is its own site, so forwarded ports don't mix up their logins. Passwords are kept in the device's secure storage.
- Pages that ask for a browser sign-in (HTTP authentication: routers, Prometheus and the like) now get a sign-in dialog instead of failing; "Remember" signs in by itself next time.
- Settings → Bookmarks and logins: edit and delete bookmarks, copy or delete saved passwords.
- The address dialog uses the whole width of the screen.

## 0.12.2

- Fix: nux could crash right when it started (more likely just after an update) while ZeroTier came up with networks it had joined before.
- Port forwarding no longer logs "Uncaught error: Connection reset by peer" when an app closes its connection abruptly.

## 0.12.1

- The background notification no longer jumps around in the notification shade: it is only updated when what it says changes (before, every bit of traffic posted it again). If you swipe it away (Android 14 and newer allow that) while connections run, it comes back.

## 0.12.0

- **SOCKS5 proxies** (Settings → Proxies), with or without a username and password. Each proxy says what goes through it: any of your hosts (also chosen in a host's settings, under Advanced) and the ZeroTier node. "Test" in its ⋮ menu checks the login and whether the proxy relays UDP.
- Hosts behind a proxy connect only through it, never directly, and say so in the hosts list (`example.com via Office proxy`); their ping goes through the proxy too. Host names are resolved by the proxy.
- ZeroTier through a proxy: ZeroTier speaks only UDP, so the proxy must relay UDP (SOCKS5 UDP ASSOCIATE). All of the node's traffic then goes to the proxy, and your own addresses are not offered to other ZeroTier members. If the proxy drops out, ZeroTier waits (sends nothing) and reconnects to the proxy by itself; the ZeroTier screen shows how it is going.

## 0.11.25

- Notification: each running forwarding's line starts with its port, then its connections, then its name: `15432 • ⇄ 2 • Database`.

## 0.11.24

- The notification icon is a little smaller again: between its old size and the full-size one of 0.11.23.

## 0.11.23

- The notification icon (the "n" in the status bar) is bigger: it fills the whole icon instead of about two thirds of it.
- Notification: while forwardings run, the title says how many ports are active (instead of the traffic), and each forwarding's line is shorter: `Database • 15432 • ⇄ 2` (⇄ counts its connections) instead of spelling out "2 connections".

## 0.11.22

- Hosts behind a jump host say so in the hosts list: `192.0.2.4 via 192.0.2.1` under the name instead of just the address.

## 0.11.21

- The background notification is more useful. While any port forwarding runs, its title is the traffic (`↑ uploaded • ↓ downloaded`) and its text lists every running forwarding on its own line: `name • port • connections`. With no forwarding, the title says how many shells are active and the text lists their hosts, one per line.
- Several forwardings can now use the same port (for example the same local port to different servers). Only one of them can be on at a time: while one is on, the others' switches are off with a note saying which one holds the port.

## 0.11.20

- New logo: the app icon (and the "n" of the notification icon) use the new rounder lettering.

## 0.11.19

- A port forwarding to a ZeroTier host itself can now go **Through SSH** instead of **Direct over ZeroTier** (a new choice in the forwarding editor). Direct stays the default: no SSH login, TCP and UDP, but it goes to the host's ZeroTier address, so a service that listens only on the host's localhost (many databases and dev servers) cannot be reached. Through SSH works like `ssh -L` and reaches those too (TCP only).

## 0.11.18

- Port forwardings under a host: a tap opens the forwarding's menu (open in a browser tab, edit, and now **delete**), as a long press did; the switch still turns it on and off. "Add port forwarding" is now **Create port forwarding**, a plain full-width row instead of an outlined button.

## 0.11.17

- **Less battery in the background.** Android killed nux for using too much CPU while it sat in the background with nothing to do: the ZeroTier node kept running. Now, two minutes after you leave nux with no terminal or forwarding in use, the node stops, and it starts again when you come back (or when a connection needs it). The memory checking added for the ZeroTier crash hunt is off too: it found the bug fixed in 0.11.11 and has caught nothing since, and it made every one of ZeroTier's allocations much more expensive.
- A ZeroTier host's menu shows how it is reached: **Direct** (with the public address and port the traffic goes to) or **Relayed** through a ZeroTier root server, with ZeroTier's own latency.
- Fixed a memory leak in ZeroTier of a few megabytes an hour (about 50 MB a day of uptime): its library built every status event, about 19 KB each, and threw it away without freeing it, because nux does not listen to those events.

## 0.11.15

- ZeroTier node details name the peers after your hosts: nux learns which member has which address from the traffic to it (and reads it straight from ZeroTier's RFC4193 and 6PLANE IPv6 addresses), and remembers it, so a host is recognised from the first connection on. Tap a named peer to open a terminal on it.
- ZeroTier screen: the network and node rows lead to their details (chevrons), with the icons centred; copying an id and leaving a network moved to the details screens.

## 0.11.14

- **Snippets**: saved terminal commands you run in two taps from a terminal tab's ⋮ → Snippets (a long press types the command without running it, to edit it first). It comes with useful presets (disk space, biggest folders, large files, processes by memory or CPU, open ports, the system log, failed services, Docker containers and more); add, edit, reorder and delete them in Settings → Snippets.
- **ZeroTier details**: tap a network to see its status, type, every assigned address (with its prefix), the routes the controller pushed, MAC and MTU; tap the node id (or ⋮ → Node details) for the node's status, UDP port and its peers: root servers and other nodes, with latency, version, and whether the traffic goes directly (and over which address) or is relayed. Tap an id or address to copy it.
- nux no longer keeps running after you close it with nothing to do: once the app is closed (Back or the notification's Stop) and no terminal or forwarding is active, it disconnects, stops ZeroTier and quits.

## 0.11.13

- Screen transitions are quicker (200 ms), and swiping back no longer previews the previous screen.

## 0.11.12

- Screens now open and close with Android's own transition (the zoom), and on Android 14+ show the back-gesture preview while you swipe back, instead of nux's own fade and slide.

## 0.11.11

- **Fixed the random crashes.** ZeroTier's library wrote past the end of a buffer whenever a ZeroTier peer had more than 16 network paths (or a network more than 16 addresses or 32 routes), damaging memory that belonged to the rest of the app; nux then crashed later, in unrelated places. The memory checking added in 0.11.9 caught it in the act. The checking stays on for now, to make sure nothing else is lurking.

## 0.11.10

- Screens (Settings and everything opened from it, hosts, keys, forwardings) open with a short fade and slide instead of appearing at once, and close the same way.
- The git sign-in dialog no longer remembers the credentials for the workspace unless you tick the box.

## 0.11.9

- **Memory checking for ZeroTier**, to find the crashes: ZeroTier's library now gets its memory from a guarded allocator. If it writes past a buffer or into memory it already freed, it stops right there and the next start's crash report names the ZeroTier function, instead of quietly damaging memory and crashing later somewhere else. Its numbers are in the log (`Memory guard ...`). It costs a little memory and speed while ZeroTier runs; it will be turned off once the cause is found.

## 0.11.8

- **Much faster and smoother SSH**: connections now prefer ChaCha20-Poly1305 (then AES-CTR) over AES-GCM, which was about 15–20 times slower in nux's SSH library and kept the app busy for seconds per few MB. Incoming data is handed over in small pieces, so the screen keeps drawing while a file downloads. A 6 MB file took 6 s before and takes about 0.3 s now (measured over loopback).
- ZeroTier: starting and stopping the node no longer overlap, and the switch waits while the node changes state; tapping it repeatedly restarted the ZeroTier library over and over.

## 0.11.7

- Back in an archive goes up a folder, and in a database table returns to the tables, before it leaves the file.
- Big photos no longer freeze the app while they open: they are drawn at up to twice the screen's size (sharp when zoomed), the bytes are not decoded as text for nothing, and the spinner shows how much has arrived.

## 0.11.6

- **Archives** open as folders you can walk through: tar (gz, xz, bz2, zst), zip, jar and apk, 7z, rar and deb. Tap a file to open it (unpacked on the server), long-press to extract it; ⋮ → Extract to unpacks everything next to the archive. A single compressed file (`log.gz`) opens decompressed. Tapping an archive in the file browser opens it.
- **SQLite databases** show their tables and views with row counts; a table opens as rows (100 at a time, tap a cell for its full value). Read-only.
- **Details** from the server for media (duration, codecs, resolution, tags), PDFs (info and the text of the first pages), pictures (EXIF) and programs (ELF header, libraries, readable text): shown for media and PDFs, ⋮ → Details for pictures and other binaries. ⋮ → Show bytes still shows the hex view.
- **SVG** files are drawn (pinch to zoom); ⋮ → Show source edits them.
- **HTML** files can be shown rendered (⋮ → Show rendered), without scripts.
- These use the server's own tools (tar, unzip, 7z, sqlite3 or Python, ffprobe, pdfinfo, exiftool, readelf, file, strings); when none is there the viewer says which would do.

## 0.11.5

- Catching the cause of the crashes: nux now asks Android to guard a sample of its memory, so when something corrupts it the crash report says what and where (the allocation and the code that freed it). Crash reports in the log name library files instead of masking them as hosts.

## 0.11.4

- *Switch workspace* (tab overview ⋮ and the workspace drawer) lists the workspaces right away; it was empty until Home's list had been opened.
- A native crash (one in the terminal, ZeroTier or system code) is now logged on the next start with where it happened, so it can be found and fixed. Earlier crashes still kept by Android are reported once more with that detail.
- A dropped connection no longer logs three "Uncaught error" lines.
- Shared logs mask every host name, not only those ending in common domains.
- **Log → ⋮ → Save to folder** saves the log (hosts masked, as when shared) where you pick.

## 0.11.3

- **Tab order**: long-press a card in the tab overview (or a tab in the tablet strip) and drag it to move it. A long press without moving still opens the tab's sheet.
- The tab overview's ⋮ has the workspace actions: switch to another workspace (or make a new one) and close the current one. Home sits with Activity and Settings; Keys and ZeroTier are in Settings.
- Home's workspace list and a tab's long-press sheet show the whole host and path instead of cutting them.
- Diffs have their own text size: ⋮ → Text size on the diff and commit screens, or pinch the diff.
- Editor: when the keyboard comes up, the cursor's line scrolls to the middle of what stays visible.
- Editor: swiping the keyboard's space bar to move the cursor no longer deletes a character at the start of a line.
- Fixed a crash when connections opened right after starting nux: the background service could be told to update before it had started, and Android closed the app.
- When nux closed unexpectedly (a crash, or Android stopping it), the next start says so in Activity and writes the reason to the log.

## 0.11.2

- The terminal follows the keyboard right away again: holding its size until the keyboard settled did not stop repeated lines and made it lag.

## 0.10.7

- **Terminal paste**: text with several lines pasted from the keyboard's clipboard arrives as one paste (the shell shows it before running it) instead of being typed line by line; Windows line endings no longer count twice.
- **Terminal and the keyboard**: while the keyboard slides in or out the terminal keeps its size and is resized once at the end, so the server gets one new window size and lines no longer repeat on screen.
- **Long press in the terminal** selects the word under your finger and shows the handles at once, without dragging.

## 0.10.6

- **Links** tapped in a terminal or a Markdown file ask where to open them: **In a tab** (nux's browser) or **In another app**; Copy is there too.

## 0.10.5

- A new version shows in Activity (with the dot on the tab count) instead of as a card on Home; tapping it opens Settings → update.

## 0.10.4

- **Forwardings in Activity**: turning one on shows it starting (Cancel turns it off), a dropped connection shows the reconnecting attempts and "Works again", a forwarding that gives up is a failure with Try again, and turning one off is noted.
- Tapping nux's notification opens nux as before, not the Activity sheet.

## 0.10.3

- **Activity**: one place for what nux is doing and what happened: git fetch / pull / push with progress, uploads and downloads, forwardings that stopped (with Try again), dropped connections, updates, failed git commands and every message a snackbar showed. Running operations can be cancelled from there. Open it from ⋮ → Activity in any tab or the tab overview, or by tapping nux's notification. The tab count shows a small spinner while something runs and a dot when something new happened (red for a failure). It is kept until nux restarts.
- The tab overview has **Activity** next to Home, and ⋮ → **Close all tabs** (pinned tabs stay; unsaved ones ask).
- A failed git action's message has **Details** with git's whole output.
- **Undo and Redo** sit on one line in the editor's menu; buttons on such lines (also Back / Forward / Reload in the browser) are big and easy to hit.

## 0.10.2

- **Terminal and editor settings** pick colours and fonts from compact dropdowns (with a preview of each) instead of rows of chips.
- **Editor ⋮ → View**: Wrap lines, Status bar (it can be turned off) and Extra keys, together.
- The editor status bar keeps clear of rounded screen corners; its encoding and line-endings menus open above it (they came up empty).
- Menus keep long choices (like "Two rows, more symbols") on one short line.
- **Git progress and output**: while fetch, pull or push runs, the workspace card shows a progress bar and git's latest line ("Receiving objects: 45%"); a failure stays there. Tap it (or ⋮ → Git output) for the full output, live, with Cancel and Copy, and the earlier commands of the workspace with theirs.
- The extra keys previews in Settings show every key (rows no longer get cut off on the right).
- **Custom extra keys by drag and drop**: hold a key and drag it within or between rows, onto New row, or onto Remove; tap a key to change what it types and what a long press offers; + adds a key. Edit as text is still there.

## 0.10.1

- **Settings → Appearance → Terminal and editor**: colour schemes for the terminal (Solarized, Dracula, One Dark, Gruvbox, Nord, Monokai, Tokyo Night, GitHub Light) and the editor (GitHub, Monokai, Nord, Tokyo Night, Xcode, IntelliJ and more), fonts (JetBrains Mono, Fira Code, Hack, Source Code Pro), text size and line spacing, with live previews.
- The workspace drawer offers Try again when opening the workspace failed.
- **Settings → Log**: how much space the log takes, the latest lines (filter to warnings or errors), Share and Clear.
- **Settings → Backup**: export your settings to a file and restore them (on this or another device).
- Background connections in Settings show a green "All set" when nothing needs your attention.
- **New icons**: the app icon is the nux wordmark, the notification icon an n.
- **Editor status bar**: line and column (and how much is selected), the language, encoding and line endings; tap them to go to a line or change the encoding or line endings. It makes room while the keyboard is up.
- **Side-by-side diffs**: old on the left, new on the right; on by default on wide screens, ⋮ → Side by side on any diff to switch.
- **Extra keys you can set up** for the terminal and the editor (Settings → Extra keys, or ⋮ → Extra keys in the tab): one row, two rows, two rows with more symbols, or your own layout written as text.
- **Hold a key** above the keyboard to repeat it (arrows, ⌫, symbols); keys with a dot offer more on a long press (`(` → `()`, `((`; `-` → `_`, `=`; `&` → `&&`, `2>&1` …): slide to one and let go. A pair like `()` puts the cursor inside. Hold Ctrl or Alt to keep it on.
- **Open files from the terminal**: long-press a path in the output (`src/app.py:40` from grep or a compiler, `/etc/hosts`, `~/.bashrc`) and tap Open: it opens in an editor tab, at that line. A long press now selects the whole path.
- **Save as root**: when your user may not write a file, saving offers to save it through sudo (also in ⋮ while editing). The sudo password is asked each time and goes to sudo directly, never stored.
- **Open with nux**: text and code files from other apps (a file manager, an email attachment) open in an editor tab, with the extra keys, find and replace; Save writes them back when the app allows it.
- **Share to nux**: share files (or text) from any app, pick a host, go to the folder and tap Upload here.
- **Share from nux**: ⋮ → Share in an editor, and Share on a file in the file browser, send the file to another app.
- **Whole folders**: Download folder (keeps its subfolders, under Downloads), and ⋮ → Upload folder in the file browser.
- **Switching branch with uncommitted changes** asks whether to carry them over or stash them; when the other branch changes the same files, it offers to stash.

## 0.10.0

- **Git history**: Version control ⋮ → History shows the commits with a branch graph and branch/tag labels (this branch or all branches); tap one to see its message and the changes of each file. Long-press a file or folder in the tree → History or Blame (who changed each line, and in which commit).
- **Conflicts**: when a merge, rebase, cherry-pick or revert stops on conflicts, a card says so with Continue and Abort. Tap a conflicted file to pick Yours, Theirs or Both for each block, then Save and mark resolved.
- **Stage part of a file**: in a file's diff, each changed part has Stage this part / Unstage this part.
- **Stash**: Stash changes, and a Stashes list to apply, pop or drop.
- **Branches and tags**: rename or delete a branch (a branch that is not merged asks again), create and push tags.
- **Push preview**: Push lists the commits it will send; when the server rejects it, nux explains and offers a force push that refuses to overwrite work you have not seen (force-with-lease).
- **Sign-off** chip on the commit box.
- Every git action's result has **Command**, showing the git command that does the same.
- Swiping down on a tab's header opens the tab overview as soon as your finger moves, without waiting for you to let go or swipe fast.

## 0.9.9

- **Browser**: Back, Forward and Reload sit on one row at the top of the menu.
- **Workspace drawer without a workspace** is tidier: a short card, your workspaces as tiles, one New workspace button, and the explanation only while you have none.
- Fixed two Home buttons on the empty tab overview.

## 0.9.8

- **Calmer zoom on the tab overview**: only the tab's own picture grows out of (or shrinks into) its card; the other cards and their outlines stay where they are.
- **Browser**: no address field on the page any more. Tap the tab's title in the header to change the address (New browser tab asks for it first).

## 0.9.7

- **The tab overview moves**: closing a tab slides the others into their new places; a card swiped away fades as it goes, rides above its neighbours with a shadow, and a haptic tick marks the point where letting go closes it. Opening the overview zooms out from the tab you were on, and picking a card zooms into it.
- **Git sign-in**: a fetch, pull or push that needs a username and password now asks for them (an access token works as the password), optionally remembered for the workspace. They reach git through its input, never a command line or a file on the server.
- **Browser tab**: ⋮ on the tab overview → New browser tab. An address bar (type an address, `localhost:8080`, or words to search), Back / Forward / Reload, Open in another app and Copy link in ⋮; Back goes back in the page. Long-press a port forwarding → Open in browser tab opens `http://localhost:<port>` (starting the forwarding if it is off). Tabs keep their page across restarts.
- The editor key bar no longer closes the keyboard, and it is a little taller.
- The branch menu (and every menu) stays on screen.
- The "Tab closed" snackbar (and others with a button) goes away by itself.

## 0.9.6

- **Find and replace** in the editor (⋮ → Replace while editing, or the ⇄ button in the find bar), with match case and regex.
- **Go to line** (⋮ → Go to line).
- **An editor key bar** while editing: Tab and outdent, arrows, Home/End, undo/redo, and the symbols code needs ({} () [] <> ; : = " ' ` / \ | & …).
- **Changed on the server?** Saving a file someone else changed now offers Show changes: a line diff of the server's copy against yours, then Overwrite or Discard mine.

- **Git in the workspace drawer** (Version control): a commit box (with Amend), **Staged** and **Changes** with a + / − on each file to stage or unstage, Stage all / Unstage all, and a tap on a file shows its diff. Long-press a change to discard it (asks first).
- **Branches**: tap the branch on the workspace card to switch or create one.
- **Pull, Push and Fetch** in the workspace card's ⋮. When the branches have diverged, nux explains and asks: rebase or merge. A new branch is offered to be published. git never waits for a password it cannot get.
- **Fixed: tabs sometimes could not be switched** from the overview (taking the preview of an unpainted tab failed and stopped the switch).
- File paths on the tab overview's cards keep their end visible too (`…/lib/src`).
- Fixed an error when the workspace card's menu stayed open while the drawer closed.

## 0.9.4

- **Home tab**: the hosts tab is now Home, with Hosts and Workspaces pages (swipe or tap the bar). On Workspaces, tap one to open, rename or delete it; ⋮ has Add host and New workspace.
- **Workspace tree**: long-press any file or folder for its details (size, date, owner, permissions) and Open, Open in file browser, Open terminal here, Copy path.
- The tab's icon in the header opens the workspace drawer.
- The tab overview opens scrolled to the tab you were on.
- File paths under a tab's name keep their end visible (`…/lib/src`) when they do not fit.
- Pictures and hex views no longer offer a text size, and menus no longer show empty sections.

## 0.9.3

- **The log is kept across launches** (up to about 2 MB) and **crashes are written to it** the moment they happen, so they are still there after nux restarts. Settings → Share log sends it as a text file, with hosts and addresses hidden.

## 0.9.2

- **Quick open is fast in big projects**: the file list is remembered between openings (refreshed in the background), and matching runs off the main thread while you type.
- **The workspace drawer looks like the rest of nux**: folder and file icons, rounded rows, change letters in small badges, and Explorer / Version control as a segmented switch.
- The project tree **opens at the file you are on** (or the last one you opened from it), with that file marked.
- **Open terminal** in the workspace card's ⋮ starts a terminal in the workspace folder.
- **Encoding and line endings in the editor**: the file's encoding (UTF-8, UTF-8 BOM, UTF-16, ISO 8859-1, Windows-1251) and line endings (LF, CRLF, CR) are detected and kept when saving. ⋮ → Encoding reads it again in another one, Save with encoding converts it, Line endings changes them.
- With no tabs open, the Hosts button sits in the middle of the screen.
- Quick connect is gone: add a host instead.

## 0.9.1

- **Port forwarding under a host, tidied**: a plain chevron at the end of the host opens them in a subtle panel attached below it; TCP/UDP badges on every forwarding; regular font; a full-width "Add port forwarding" button.
- While they are hidden, the strip under the host reads like "2 ports, 3 connections" with the traffic.
- More one-tap ports in the editor: SSH, HTTP, HTTPS, RDP, VNC, SMB, PostgreSQL, MySQL, Redis, MongoDB, dev server, Minecraft.

## 0.9.0

- **Workspaces**: a folder on a host with its own tabs. Open one from a file browser (⋮ → Open as workspace) or from ☰ on the tab overview. Switching workspaces swaps all tabs; the others keep running in the background and come back as you left them, also after a restart.
- **The workspace drawer** (☰ on the tab overview): the workspace, its branch, the project tree with changed files marked, and Version control with the list of changes. Tap a file to open it; long-press a folder to open it in a file browser or a terminal.
- **Quick open and Search in files** in a workspace (⋮ of any tab, or the workspace card): find a file by a few letters of its name, or find text in all files (ripgrep or grep on the host, case-insensitive unless you type a capital) and open it at that line.
- **Stopping a forwarding really stops it**: connections that were already open (a game, a database session) used to keep going through a stopped forwarding, over ZeroTier and SSH alike. They are now closed too.
- Forwarding options read "Connections from LAN" and "Auto start".

## 0.8.0

- **Forwardings live under their host.** The ⇄ button at the end of a host tile slides its forwardings out: each shows its ports, a switch and, while on, connections and traffic. When they are hidden and some run, a strip under the host shows how many and how much traffic. The separate Port forwarding screen is gone.
- **A simpler forwarding editor**: the host is the one you opened it from; Here → there / There → here / SOCKS; one-tap destination ports (PostgreSQL, MySQL, Redis, HTTP, SSH); the port here is suggested for you; one line shows where traffic goes; options are two chips.
- **TCP and UDP in one forwarding** for hosts on a ZeroTier network. Your existing ZeroTier forwardings move under the host with that address (a host is added when there is none).

## 0.7.6

- **Smoother forms**: typing in the port-forwarding editor (or any screen over your tabs) no longer stutters while the keyboard opens; the open terminal behind it was being resized on every frame.
- **Faster file browser**: large folders open and sort much faster, and folders with many links load in one go.
- **Big text files** open the first 512 KB right away (Load all for the rest), decode in the background and skip syntax colouring above 1 MB, so opening them no longer freezes the app.
- **Scrollbars** you can drag in the file browser and in text, Markdown and hex views.
- **Copy and paste**: selecting text in the terminal shows Copy, Paste and Select all; the text editor gets Cut, Copy, Paste and Select all on its selection.
- Leaving a **ZeroTier** network asks first.
- **Add buttons** at the bottom of Keys, Port forwarding and ZeroTier, instead of in the ⋮ menu.
- Host pings refresh every 10 seconds again; a host that does not answer shows just an empty dot.
- The unused "predictive back" setting is gone.

## 0.7.5

- **Connections survive closing nux**, like Termux: closing nux from the recent apps no longer ends your terminals, file browsers or port forwards while the background notification is there. Opening nux again brings back every tab exactly as you left it. "Disconnect all" in the notification ends everything.

## 0.7.4

- **More reliable background connections**: when Android refuses to start the background service (it does that while nux is in the background), nux notices, keeps trying, and starts it as soon as you come back, so the notification and your forwards no longer disappear for good.
- **Settings → Background connections** shows whether notifications are allowed and whether nux is exempt from battery optimisation, with a button to fix each. nux asks once for the battery exemption, like Termux.
- **Settings → Share log**: what nux did since it started (hosts and addresses hidden), to attach to a bug report.
- Host pings refresh every 5 seconds. Connected hosts are measured over their SSH session, so hosts behind a jump host show a ping too while connected.

## 0.7.3

- The host editor has one big **Save** button (no "Save and connect").
- Hosts reached through **ZeroTier** show their ping too, while ZeroTier is on and the network is up.
- The tab overview no longer splits tabs into sections by host group.

## 0.7.2

- **ZeroTier**: networks show their names instead of only their ids, and turning ZeroTier on with several networks no longer crashes nux.
- Opening a tab from the tab overview no longer plays a sliding animation in its header (it happened after closing tabs there).
- The background notification's **Disconnect all** always works, and the notification goes away when you close nux from the recent apps (closing nux ends its connections; the notification used to stay behind with a button that did nothing).
- **Open terminal here** in the file browser's ⋮ menu: a shell on the same host, in the folder you are looking at.

## 0.7.1

- **No more floating buttons**: Add host, Upload, Add key, Join network and Add forward are in the ⋮ menu of their tab or screen (Stop all too), so nothing covers the content.
- **New hosts list**: hosts are small tiles with a reachability dot and the round-trip time to their SSH port (refreshed every 20 seconds), the name and just the address. Tap a host for its menu: **SSH** and **SFTP** side by side, then port forwarding, edit, duplicate and delete. The search bar and the letter avatars are gone.
- Tab previews in the overview are sharp (rendered for the screen's density).
- The hosts tab's ⋮ menu no longer shows a stray divider.
- **Cleaner tab bar**: only the tab count and ⋮ are left; every action (new folder, transfers, edit, save, find, show source…) is in the ⋮ menu. The file browser's menu is shorter, with **Sort** and **View** submenus; a dot on ⋮ means transfers are running.
- **Denser file lists** with the owner of each file and relative dates ("5 min ago", "yesterday"). The exact date, size in bytes, permissions, owner and group are in the file's ⋮ sheet.
- The tab overview's top bar is now part of the background, without the "nux" title.
- **Sessions stay alive in the background**, like in Termux: while a terminal or file browser is connected, nux keeps running with a notification ("2 SSH connections"), so switching apps no longer drops your sessions. The notification's "Disconnect all" closes everything; port forwards share the same notification.
- Tapping the terminal really brings the keyboard back after Back has hidden it (the 0.7.0 fix did not work on phones).
- Installing a key on a server shows its progress on the "Install on a server" row; the result comes as a message with a "Use key" button (no more dialog).
- Messages at the bottom sit just above the edge again, not far up the screen.
- The file browser tells you when the connection is lost: right away when it closes, or after 20 seconds when the server stops answering (a dropped network). The folder you were in stays visible under a "Reconnect" bar, and an error while opening a folder is now shown even when a folder is already on screen.

## 0.7.0

- **Text size everywhere**: terminal and files have separate sizes. Change them from a tab's ⋮ menu, by pinching the text with two fingers, or in Settings → Text.
- **Denser terminal** by default, with adjustable line spacing in Settings → Text.
- A **new ⋮ menu** that opens instantly: in a tab it shows that tab's actions and Settings; in the tab overview it leads to hosts, quick connect, port forwarding, keys, ZeroTier and settings.
- The tab header now stands apart from the tab's content, and swiping between tabs is quicker.
- Tapping the terminal brings the keyboard back after Back has hidden it.
- Web links in the terminal are underlined, and nux asks before opening one (or copies it).
- Leaving edit mode is easy: a ✓ button, Back, or switching a Markdown file to its rendered view; unsaved changes can be saved or discarded.
- Back in a file opened from the file browser closes the file and returns to the browser (it used to move the browser up a folder instead).
- Checkboxes in Markdown files are visible in dark mode.
- Messages at the bottom sit higher and can be swiped away sideways.
- A wrong password now says so (instead of "Cancelled") and nux asks for it again.
- Turning ZeroTier off really stops it. Connections and forwards no longer start it again until you turn it back on.
- Host key fingerprints now look like OpenSSH's (`ssh-keygen -l`), so you can compare them with the server's. Hosts you already trusted stay trusted.

## 0.6.0

- **Edit files**: open a file, tap the pencil, change it and save. If someone changed the file on the server meanwhile, nux asks whether to overwrite it or take their version. Undo and redo are in the menu; tabs with unsaved changes show a dot and ask before closing.

## 0.5.0

- **ZeroTier built in**: nux runs its own ZeroTier node (no VPN permission, no separate app). Join networks by id, see their status and your addresses, and copy the node id to authorize it.
- Hosts can be reached **through a ZeroTier network**: turn it on in the host's settings, and SSH, files and forwarding go over ZeroTier.
- **ZeroTier port forwarding** without SSH, for **TCP and UDP**: a port on your phone reaches a device in your ZeroTier network.

## 0.4.0

- **Port forwarding**: local (`ssh -L`), remote (`ssh -R`) and SOCKS proxy (`ssh -D`) rules per host, with a sentence that explains what each rule does. Turn them on and off from the hosts list, see open connections and traffic, start rules together with nux.
- Forwarding keeps running in the background with a notification that shows the traffic and can stop everything. A dropped connection reconnects by itself.
- A port that is already taken, or a rule that clashes with another one, is explained instead of failing silently.

## 0.3.0

- **Files**: browse a host's files over SFTP in a tab. Sort, show hidden files, select several, rename, move, delete, change permissions, create folders, bookmark folders, open a terminal in a folder.
- **Transfers**: upload from your phone and download to it, with progress. An interrupted transfer continues where it stopped. Save downloads anywhere or share them.
- **Viewer**: open text files with syntax highlighting, line numbers, search and line wrapping. Markdown is shown formatted, images as images, and binary files as hex. Very large files open quickly and load the rest on request.

## 0.2.0

- **SSH terminal** in tabs: open a host and get a shell. Tabs work like Chrome's: swipe the header to switch, swipe down (or tap the counter) for all tabs, swipe a card away to close it, with Undo. Your tabs come back after a restart.
- **Hosts**: save servers with keys, an optional saved password, a jump host, a group and a colour. Or type `user@host` into Quick connect.
- **SSH keys**: generate Ed25519, ECDSA or RSA keys, or import OpenSSH, PEM, PKCS#8 and PuTTY keys. Share the public key as text or a QR code, install it on a server in one tap, protect keys with a passphrase or the device lock.
- **Server keys are checked**: nux asks before trusting a new server and warns loudly if a server's key changes.
- Extra keys above the keyboard: Esc, Tab, Ctrl, Alt, arrows and the symbols phone keyboards hide.

## 0.1.0

- First build: settings (theme, language), in-app updates from GitHub releases with an optional beta channel, and this changelog.
- SSH, SFTP, port forwarding and the editor come next.
