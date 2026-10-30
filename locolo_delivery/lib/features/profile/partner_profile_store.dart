import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/partner_profile.dart';

class PartnerProfileStore extends ChangeNotifier {
  PartnerProfileStore._();

  static final PartnerProfileStore instance = PartnerProfileStore._();

  static const _personalKey = 'delivery_personal_details';
  static const _vehicleKey = 'delivery_vehicle_details';
  static const _bankKey = 'delivery_bank_details';

  PersonalDetails personal = PersonalDetails.defaults;
  VehicleDetails vehicle = VehicleDetails.defaults;
  BankDetails bank = BankDetails.defaults;
  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    personal = _readPersonal(prefs);
    vehicle = _readVehicle(prefs);
    bank = _readBank(prefs);
    loaded = true;
    notifyListeners();
  }

  Future<void> savePersonal(PersonalDetails value) async {
    personal = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_personalKey, jsonEncode(value.toMap()));
    notifyListeners();
  }

  Future<void> saveVehicle(VehicleDetails value) async {
    vehicle = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_vehicleKey, jsonEncode(value.toMap()));
    notifyListeners();
  }

  Future<void> saveBank(BankDetails value) async {
    bank = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bankKey, jsonEncode(value.toMap()));
    notifyListeners();
  }

  PersonalDetails _readPersonal(SharedPreferences prefs) {
    final raw = prefs.getString(_personalKey);
    if (raw == null || raw.isEmpty) return PersonalDetails.defaults;
    try {
      final map = (jsonDecode(raw) as Map).map(
        (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
      );
      return PersonalDetails.fromMap(map);
    } catch (_) {
      return PersonalDetails.defaults;
    }
  }

  VehicleDetails _readVehicle(SharedPreferences prefs) {
    final raw = prefs.getString(_vehicleKey);
    if (raw == null || raw.isEmpty) return VehicleDetails.defaults;
    try {
      final map = (jsonDecode(raw) as Map).map(
        (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
      );
      return VehicleDetails.fromMap(map);
    } catch (_) {
      return VehicleDetails.defaults;
    }
  }

  BankDetails _readBank(SharedPreferences prefs) {
    final raw = prefs.getString(_bankKey);
    if (raw == null || raw.isEmpty) return BankDetails.defaults;
    try {
      final map = (jsonDecode(raw) as Map).map(
        (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
      );
      return BankDetails.fromMap(map);
    } catch (_) {
      return BankDetails.defaults;
    }
  }
}
