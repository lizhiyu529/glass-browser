class UrlInput {
  const UrlInput._();

  /// Turns whatever the user typed into a URL: a bare host gets https, a
  /// phrase without dots or scheme becomes a Bing search.
  static String normalize(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      return 'about:blank';
    }

    if (text.startsWith('about:') ||
        text.startsWith('data:') ||
        text.startsWith('file:')) {
      return text;
    }

    if (RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(text)) {
      return text;
    }

    final looksLikeHost = RegExp(r'^[^\s/?#]+\.[^\s/?#]+').hasMatch(text) &&
        !text.contains(' ');
    if (looksLikeHost || text.startsWith('localhost')) {
      return 'https://$text';
    }

    return 'https://www.bing.com/search?q=${Uri.encodeComponent(text)}';
  }

  static String displayHost(String? url) {
    if (url == null || url.isEmpty || url == 'about:blank') {
      return 'New Tab';
    }
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) {
      return url;
    }
    return uri.host.replaceFirst(RegExp(r'^www\.'), '');
  }

  static bool isSecure(String? url) {
    return url != null && url.startsWith('https://');
  }
}
