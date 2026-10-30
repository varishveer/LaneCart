import '../profile/models/partner_profile.dart';
import '../profile/partner_profile_store.dart';
import '../../core/network/api_client.dart';
import '../../core/network/rider_auth_storage.dart';
import '../../core/session/rider_access_controller.dart';

class DeliveryAuthService {
  DeliveryAuthService({
    ApiClient? apiClient,
    RiderAuthStorage? storage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = storage ?? RiderAuthStorage();

  static final DeliveryAuthService instance = DeliveryAuthService();

  final ApiClient _api;
  final RiderAuthStorage _storage;
  final RiderAccessController _access = RiderAccessController.instance;

  Future<bool> hasSession() async {
    final token = await _storage.getToken();
    if (token == 'bypass-dev-token') {
      await logout();
      return false;
    }
    return token != null && token.isNotEmpty;
  }

  Future<String?> currentPhone() => _storage.getPhone();

  Future<bool> get isLive async {
    final mode = await _storage.getAccessMode();
    final rider = await _storage.getRider();
    final status = rider?['status']?.toString() ?? 'pending';
    return mode == 'live' && status == 'active';
  }

  Future<void> logout() async {
    await _storage.clear();
    _access.reset();
  }

  Future<String> register({
    required PersonalDetails personal,
    required VehicleDetails vehicle,
    required BankDetails bank,
    required String upiQrImagePath,
  }) async {
    final phone = personal.phone.replaceAll(RegExp(r'\D'), '');
    if (phone.length != 10) {
      throw StateError('Enter a valid 10-digit phone number');
    }
    if (bank.upiId.trim().isEmpty) {
      throw StateError('Enter your UPI ID');
    }
    if (upiQrImagePath.trim().isEmpty) {
      throw StateError('Add your UPI QR code image');
    }

    final result = await _api.postMultipart(
      '/api/riders/register',
      fields: {
        'fullName': personal.fullName,
        'phone': phone,
        'email': personal.email,
        'city': personal.city,
        'aadhaar': personal.aadhaar,
        'pan': personal.pan,
        'vehicleType': vehicle.type,
        'vehicleNumber': vehicle.number,
        'vehicleModel': vehicle.model,
        'vehicleColor': vehicle.color,
        'licence': vehicle.licence,
        'rcStatus': vehicle.rcStatus,
        'insurance': vehicle.insurance,
        'accountHolder': bank.accountHolder,
        'bankName': bank.bankName,
        'accountNumber': bank.accountNumber,
        'ifsc': bank.ifsc,
        'upiId': bank.upiId,
        'payoutMode': bank.payoutMode,
      },
      fileField: 'upiQr',
      filePath: upiQrImagePath,
    );

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final credentials = data['credentials'] as Map<String, dynamic>? ?? {};
    final password = credentials['password']?.toString() ?? '';
    final token = data['token']?.toString();
    final rider = data['rider'] as Map<String, dynamic>?;
    final accessMode = data['accessMode']?.toString() ?? 'preview';
    if (password.isEmpty) {
      throw ApiException('Registration succeeded but password was missing');
    }

    if (token != null && token.isNotEmpty && rider != null) {
      await _persistSession(
        token: token,
        rider: rider,
        accessMode: accessMode,
      );
    }

    final bankWithQr = bank.copyWith(
      upiQrImageUrl: rider?['upiQrImageUrl']?.toString() ?? '',
    );
    await PartnerProfileStore.instance.savePersonal(personal);
    await PartnerProfileStore.instance.saveVehicle(vehicle);
    await PartnerProfileStore.instance.saveBank(bankWithQr);

    return password;
  }

  Future<void> login({
    required String phone,
    required String password,
  }) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    if (normalized.length != 10) {
      throw StateError('Enter a valid 10-digit phone number');
    }
    if (password.trim().isEmpty) {
      throw StateError('Enter your password');
    }

    final result = await _api.postJson(
      '/api/riders/login',
      body: {
        'phone': normalized,
        'password': password.trim(),
      },
    );

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final token = data['token']?.toString();
    final rider = data['rider'] as Map<String, dynamic>?;
    final accessMode = data['accessMode']?.toString() ?? 'preview';

    if (token == null || token.isEmpty || rider == null) {
      throw ApiException('Invalid login response from server');
    }

    await _persistSession(
      token: token,
      rider: rider,
      accessMode: accessMode,
    );
  }

  /// Sends a password-reset request to admin. Admin sets a new password
  /// and informs the rider manually.
  Future<String> requestPasswordReset({required String phone}) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    if (normalized.length != 10) {
      throw StateError('Enter a valid 10-digit phone number');
    }

    final result = await _api.postJson(
      '/api/riders/forgot-password',
      body: {'phone': normalized},
    );

    return result['message']?.toString() ??
        'Password reset requested. Lane Cart will set a new password and inform you.';
  }

  /// Change password while logged in. Server verifies [currentPassword].
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = currentPassword;
    final next = newPassword;
    if (current.isEmpty) {
      throw StateError('Enter your current password');
    }
    if (next.length < 6) {
      throw StateError('New password must be at least 6 characters');
    }
    if (current == next) {
      throw StateError('New password must be different from the current one');
    }

    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      throw StateError('Please log in again');
    }

    await _api.postJson(
      '/api/riders/change-password',
      token: token,
      body: {
        'currentPassword': current,
        'newPassword': next,
      },
    );
  }

  /// Refresh approval status from server (pending → active unlocks data).
  Future<void> refreshSession({bool silent = true}) async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return;

    try {
      final result = await _api.getJson('/api/riders/me', token: token);
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final rider = data['rider'] as Map<String, dynamic>?;
      final accessMode = data['accessMode']?.toString() ?? 'preview';
      if (rider == null) return;

      await _storage.updateAccess(rider: rider, accessMode: accessMode);
      _applyAccess(rider: rider, accessMode: accessMode);
      await _hydrateProfile(rider);
    } catch (error) {
      if (!silent) rethrow;
    }
  }

  Future<void> hydrateAccessFromStorage() async {
    final rider = await _storage.getRider();
    final accessMode = await _storage.getAccessMode();
    final status = rider?['status']?.toString() ?? 'pending';
    _access.apply(accessMode: accessMode, status: status);
  }

  Future<void> _persistSession({
    required String token,
    required Map<String, dynamic> rider,
    required String accessMode,
  }) async {
    await _storage.saveSession(
      token: token,
      rider: rider,
      accessMode: accessMode,
    );
    _applyAccess(rider: rider, accessMode: accessMode);
    await _hydrateProfile(rider);
  }

  void _applyAccess({
    required Map<String, dynamic> rider,
    required String accessMode,
  }) {
    _access.apply(
      accessMode: accessMode,
      status: rider['status']?.toString() ?? 'pending',
    );
  }

  Future<void> _hydrateProfile(Map<String, dynamic> rider) async {
    await PartnerProfileStore.instance.savePersonal(
      PersonalDetails(
        fullName: rider['fullName']?.toString() ?? '',
        phone: rider['phone']?.toString() ?? '',
        email: rider['email']?.toString() ?? '',
        city: rider['city']?.toString() ?? 'Lucknow',
        aadhaar: rider['aadhaar']?.toString() ?? '',
        pan: rider['pan']?.toString() ?? '',
      ),
    );
    await PartnerProfileStore.instance.saveVehicle(
      VehicleDetails(
        type: rider['vehicleType']?.toString() ?? 'Bike',
        number: rider['vehicleNumber']?.toString() ?? '',
        model: rider['vehicleModel']?.toString() ?? '',
        color: rider['vehicleColor']?.toString() ?? '',
        licence: rider['licence']?.toString() ?? '',
        rcStatus: rider['rcStatus']?.toString() ?? 'Pending',
        insurance: rider['insurance']?.toString() ?? 'Active',
      ),
    );
    await PartnerProfileStore.instance.saveBank(
      BankDetails(
        accountHolder: rider['accountHolder']?.toString() ?? '',
        bankName: rider['bankName']?.toString() ?? '',
        accountNumber: rider['accountNumber']?.toString() ?? '',
        ifsc: rider['ifsc']?.toString() ?? '',
        upiId: rider['upiId']?.toString() ?? '',
        payoutMode: rider['payoutMode']?.toString() ?? 'Daily settlement',
        upiQrImageUrl: rider['upiQrImageUrl']?.toString() ?? '',
      ),
    );
  }

  /// Persist profile locally and sync to Delivery Backend.
  Future<void> syncCurrentProfile({
    PersonalDetails? personal,
    VehicleDetails? vehicle,
    BankDetails? bank,
  }) async {
    if (personal != null) {
      await PartnerProfileStore.instance.savePersonal(personal);
    }
    if (vehicle != null) {
      await PartnerProfileStore.instance.saveVehicle(vehicle);
    }
    if (bank != null) {
      await PartnerProfileStore.instance.saveBank(bank);
    }

    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return;

    final store = PartnerProfileStore.instance;
    await store.load();
    final p = personal ?? store.personal;
    final v = vehicle ?? store.vehicle;
    final b = bank ?? store.bank;

    final result = await _api.patchJson(
      '/api/riders/me',
      token: token,
      body: {
        'fullName': p.fullName,
        'email': p.email,
        'city': p.city,
        'aadhaar': p.aadhaar,
        'pan': p.pan,
        'vehicleType': v.type,
        'vehicleNumber': v.number,
        'vehicleModel': v.model,
        'vehicleColor': v.color,
        'licence': v.licence,
        'rcStatus': v.rcStatus,
        'insurance': v.insurance,
        'accountHolder': b.accountHolder,
        'bankName': b.bankName,
        'accountNumber': b.accountNumber,
        'ifsc': b.ifsc,
        'upiId': b.upiId,
        'upiQrImageUrl': b.upiQrImageUrl,
        'payoutMode': b.payoutMode,
      },
    );

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final rider = data['rider'] as Map<String, dynamic>?;
    final accessMode = data['accessMode']?.toString();
    if (rider != null) {
      await _storage.updateAccess(
        rider: rider,
        accessMode: accessMode ?? await _storage.getAccessMode(),
      );
      await _hydrateProfile(rider);
    }
  }
}
