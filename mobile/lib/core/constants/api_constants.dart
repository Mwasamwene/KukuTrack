class ApiConstants {
  // Physical device over WiFi → this PC's LAN IP. Both devices must be on the same network.
  static const String baseUrl = 'http://192.168.1.11:5000/api';
  // Android emulator (instead of a physical device): 'http://10.0.2.2:5000/api'

  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String me = '/auth/me';

  static const String farms = '/farms';
  static const String flocks = '/flocks';
  static const String tasks = '/tasks';
  static const String feed = '/feed';
  static const String eggs = '/eggs';
  static const String mortality = '/mortality';
  static const String sales = '/sales';
  static const String inventory = '/inventory';
  static const String health = '/health';
  static const String weights = '/weights';
  static const String dashboard = '/dashboard';
}
