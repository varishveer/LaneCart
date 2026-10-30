/// How often live rider screens poll the Delivery Backend for fresh data.
abstract final class AppRefresh {
  static const interval = Duration(seconds: 5);
}
