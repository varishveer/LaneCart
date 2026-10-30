import 'package:flutter/foundation.dart';

/// Gates demo/live order & earnings data.
/// `preview` (pending approval) → empty UI; `live` (admin approved) → data.
class RiderAccessController extends ChangeNotifier {
  RiderAccessController._();

  static final RiderAccessController instance = RiderAccessController._();

  String _accessMode = 'preview';
  String _status = 'pending';

  String get accessMode => _accessMode;
  String get status => _status;

  bool get isLive => _accessMode == 'live' && _status == 'active';
  bool get isPreview => !isLive;

  void apply({
    required String accessMode,
    required String status,
  }) {
    final nextMode = accessMode.trim().isEmpty ? 'preview' : accessMode;
    final nextStatus = status.trim().isEmpty ? 'pending' : status;
    if (_accessMode == nextMode && _status == nextStatus) return;
    _accessMode = nextMode;
    _status = nextStatus;
    notifyListeners();
  }

  void reset() {
    _accessMode = 'preview';
    _status = 'pending';
    notifyListeners();
  }
}
