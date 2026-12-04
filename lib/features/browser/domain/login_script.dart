import 'dart:convert';

/// The JavaScript channel the page reports typed logins on: `{"url": …, "username": …, "password": …}`.
const loginChannel = 'NuxLogin';

/// A login a page reported (the form was submitted).
typedef TypedLogin = ({String url, String username, String password});

/// Parses a [loginChannel] message; null when it is not a login.
TypedLogin? parseLoginMessage(String message) {
  try {
    final m = jsonDecode(message);
    if (m is! Map) return null;
    final url = m['url'], username = m['username'], password = m['password'];
    if (url is! String || username is! String || password is! String || password.isEmpty) return null;
    return (url: url, username: username, password: password);
  } catch (_) {
    return null;
  }
}

/// The script run on every loaded page. It watches login forms (a password field) and reports what was
/// typed when one is sent (submit, Enter, or a button for pages without real forms) on [loginChannel].
/// With [fill], it fills login forms of [origin] (`Uri.origin`, checked against the page's own) with that
/// login, also ones that show up later; [force] overwrites what is already typed (asked from the menu).
/// Running it again on the same page only changes what it fills.
String loginScript({String? origin, String? username, String? password, bool force = false}) {
  final fill = origin == null || password == null
      ? 'null'
      : jsonEncode({'origin': origin, 'username': username ?? '', 'password': password, 'force': force});
  return '(function (fill) {\n$_script\n})($fill);';
}

const _script = r'''
if (window.__nuxLogin) { window.__nuxLogin.setFill(fill); return; }
var state = { fill: null, last: '' };
function visible(e) { return !!(e.offsetWidth || e.offsetHeight || e.getClientRects().length); }
function passwords(scope) {
  return Array.prototype.filter.call((scope || document).querySelectorAll('input[type=password]'), visible);
}
function userFor(pw) {
  var scope = pw.form || document, found = null;
  Array.prototype.forEach.call(scope.querySelectorAll('input'), function (i) {
    var t = (i.getAttribute('type') || 'text').toLowerCase();
    if (['text', 'email', 'tel', ''].indexOf(t) < 0 || !visible(i)) return;
    if (i.compareDocumentPosition(pw) & Node.DOCUMENT_POSITION_FOLLOWING) found = i;
  });
  return found || scope.querySelector('input[autocomplete=username]');
}
function report(scope) {
  var filled = passwords(scope).filter(function (p) { return p.value; });
  if (!filled.length) return;
  // Changing a password (old and new): not a login to save.
  if (filled.some(function (p) { return p.value !== filled[filled.length - 1].value; })) return;
  var pw = filled[0], user = userFor(pw);
  var msg = JSON.stringify({ url: location.href, username: user ? user.value : '', password: pw.value });
  if (msg === state.last) return;
  state.last = msg;
  try { NuxLogin.postMessage(msg); } catch (e) {}
}
function setValue(input, value) {
  var setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
  setter.call(input, value);
  input.dispatchEvent(new Event('input', { bubbles: true }));
  input.dispatchEvent(new Event('change', { bubbles: true }));
}
function fillNow() {
  var f = state.fill;
  if (!f || f.origin !== location.origin) return;
  passwords().forEach(function (pw) {
    // A login form has one password field (sign-up and change forms have more).
    if (passwords(pw.form || document).length !== 1) return;
    if (pw.dataset.nuxFilled && !f.force) return;
    if (pw.value && !f.force) return;
    var user = userFor(pw);
    if (user && f.username && (f.force || !user.value)) setValue(user, f.username);
    setValue(pw, f.password);
    pw.dataset.nuxFilled = '1';
  });
  f.force = false;
}
var timer = null;
new MutationObserver(function () {
  if (!state.fill || timer) return;
  timer = setTimeout(function () { timer = null; fillNow(); }, 150);
}).observe(document.documentElement, { childList: true, subtree: true });
document.addEventListener('submit', function (e) { report(e.target); }, true);
document.addEventListener('keydown', function (e) {
  if (e.key === 'Enter' && e.target && e.target.tagName === 'INPUT') report(e.target.form);
}, true);
document.addEventListener('click', function (e) {
  var b = e.target && e.target.closest && e.target.closest('button, input[type=submit], input[type=button], input[type=image], [role=button], a');
  if (b) report(b.form);
}, true);
window.__nuxLogin = { setFill: function (f) { state.fill = f; fillNow(); } };
window.__nuxLogin.setFill(fill);
''';
