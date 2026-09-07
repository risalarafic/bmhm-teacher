class MediaUrl {
  MediaUrl._();

  static const String host = 'https://admin.bmhm-qa.org/';

  static const _knownPrefixes = [
    'https://admin.bmhm-qa.org/',
    'http://admin.bmhm-qa.org/',
    'https://bmhm-qa.org/backend_parent/',
    'http://bmhm-qa.org/backend_parent/',
    'https://bmhm-qa.org/',
    'http://bmhm-qa.org/',
  ];

  static String _relativePath(String path) {
    var clean = path.trim().replaceAll('\\', '/');
    for (final prefix in _knownPrefixes) {
      if (clean.startsWith(prefix)) {
        clean = clean.substring(prefix.length);
        break;
      }
    }
    clean = clean.replaceAll(RegExp(r'^/+'), '');
    if (clean.startsWith('backend_parent/')) {
      clean = clean.substring('backend_parent/'.length);
    }
    if (clean.startsWith('api/')) {
      clean = clean.substring('api/'.length);
    }
    return clean;
  }

  static String? resolve(String? path) {
    if (path == null) return null;
    final clean = _relativePath(path);
    if (clean.isEmpty) return null;
    if (clean.startsWith('http://') || clean.startsWith('https://')) return clean;
    return '$host$clean';
  }

  static List<String> candidates(String? path) {
    final resolved = resolve(path);
    if (resolved == null) return const [];
    return [resolved];
  }
}
