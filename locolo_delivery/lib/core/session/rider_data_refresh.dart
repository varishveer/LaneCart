import 'package:flutter/foundation.dart';

/// Bumps when rider order/earnings data should reload across tabs.
class RiderDataRefresh extends ChangeNotifier {
  RiderDataRefresh._();

  static final RiderDataRefresh instance = RiderDataRefresh._();

  void notifyChanged() {
    notifyListeners();
  }
}
