class AppConfig {
  /// The local IP address of your server.
  /// Change this single value when switching networks.
  static const String serverIp = '192.168.68.155';
  
  /// The port your backend is running on.
  static const String serverPort = '8000';

  /// The full base URL for API requests.
  static const String baseUrl = 'http://$serverIp:$serverPort/api';
}
