class ApiConstants {
  static const String baseUrl = 'http://10.0.2.2:5000/api'; // Android emulator → localhost
  // For physical device, change to your machine's local IP, e.g. 'http://192.168.1.x:5000/api'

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
