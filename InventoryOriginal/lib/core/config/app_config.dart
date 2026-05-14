class AppConfig {
  /// The local IP address of your server.
  /// Change this single value when switching networks.
  static const String serverIp = '172.22.84.114';
  
  /// The port your backend is running on.
  static const String serverPort = '8000';

  /// The full base URL for API requests.
  static const String baseUrl = 'http://$serverIp:$serverPort/api';
}
