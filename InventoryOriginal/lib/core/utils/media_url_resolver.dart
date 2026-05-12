import '../config/app_config.dart';

/// Utility class to normalize media URLs from the backend.
class MediaUrlResolver {
  static const String _serverIp = AppConfig.serverIp;

  /// Normalizes a URL returned by the backend.
  /// Replaces 'localhost' with the actual server IP to ensure it works on emulators and physical devices.
  static String? normalize(String? url) {
    if (url == null || url.isEmpty) return null;
    if (!url.startsWith('http')) return url;

    String normalized = url;

    // 1. Handle localhost -> IP
    if (normalized.contains('localhost')) {
      normalized = normalized.replaceFirst('localhost', _serverIp);
    } else if (normalized.contains('127.0.0.1')) {
      normalized = normalized.replaceFirst('127.0.0.1', _serverIp);
    }

    // 2. Ensure port 8000 is present if it's an IP-based URL pointing to our server
    // (Only if it doesn't already have a port)
    if (normalized.contains(_serverIp) && !normalized.contains(':8000') && !normalized.contains(':443')) {
      // Find where the IP ends and insert :8000
      // e.g. http://192.168.1.110/storage -> http://192.168.1.110:8000/storage
      final ipIndex = normalized.indexOf(_serverIp);
      final insertIndex = ipIndex + _serverIp.length;
      normalized = normalized.substring(0, insertIndex) + ':8000' + normalized.substring(insertIndex);
    }

    return normalized;
  }
}
