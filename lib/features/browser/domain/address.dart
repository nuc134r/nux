/// What the address bar opens for what was typed: a URL as is; `localhost:8080`, an IP address or a host
/// name with a dot as a site (http for local and private addresses, which forwarded ports usually are,
/// https otherwise); anything else as a web search.
Uri addressToUri(String input) {
  final text = input.trim();
  final parsed = Uri.tryParse(text);
  if (parsed != null &&
      parsed.hasScheme &&
      (parsed.scheme == 'http' || parsed.scheme == 'https' || parsed.scheme == 'about')) {
    return parsed;
  }
  final host = text.split(RegExp(r'[/:?#]')).first.toLowerCase();
  final looksLikeHost = !text.contains(' ') && (host == 'localhost' || host.contains('.') || _ip.hasMatch(host));
  if (looksLikeHost) {
    final local = host == 'localhost' || _ip.hasMatch(host) || host.endsWith('.local') || host.endsWith('.lan');
    return Uri.parse('${local ? 'http' : 'https'}://$text');
  }
  return Uri.https('duckduckgo.com', '/', {'q': text});
}

final _ip = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');

/// The address of a forwarded port on this device.
Uri forwardedPortUri(int port) => Uri.parse('http://localhost:$port/');

/// Where saved logins belong: `scheme://host:port`, always with the port (forwarded ports all live on
/// `localhost`, and each is a different site). Null for pages that are not http(s).
String? webOrigin(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) return null;
  return '${uri.scheme}://${uri.host}:${uri.port}';
}

/// [origin] without the scheme and default ports, for people (`localhost:8080`, `example.com`).
String originLabel(String origin) {
  final uri = Uri.parse(origin);
  final defaultPort = (uri.scheme == 'http' && uri.port == 80) || (uri.scheme == 'https' && uri.port == 443);
  return defaultPort ? uri.host : '${uri.host}:${uri.port}';
}

/// Whether [url] is a page on a port forwarded to [port] on this device.
bool isForwardedPortUrl(String url, int port) {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return false;
  return const {'localhost', '127.0.0.1', '::1'}.contains(uri.host) && uri.port == port;
}
