class ApiConfig {
  static const String ip = '192.168.1.7';
  static const String port = '8000';
  // Gunakan '10.0.2.2' jika menguji via Android Emulator, atau IP Wi-Fi laptop jika via HP fisik.
  static const String baseUrl = 'http://$ip:$port/api';
  static const Duration timeout = Duration(seconds: 15);
}
