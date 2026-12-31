import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharp_cut/utils/helpers/convertion.dart';

class TokenStorage {
  static const String _tokenKey = 'auth_token';
  static const String _deviceIdKey = 'device_id';
  static const String _modeKey = 'auth_mode';
  static const String _isChairKey = 'auth_is_chair';
  static const String _isCashierKey = 'auth_is_cashier';
  static const String _syncTimeKey = 'auth_sync_time';
  static const String _shopModelKey = 'auth_shop_model';

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null) {
      deviceId = generateUniqueInt().toString();
      await prefs.setString(_deviceIdKey, deviceId);
    }
    return deviceId;
  }

  Future<void> saveMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode);
  }

  Future<String?> getMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_modeKey);
  }

  Future<void> saveIsChair(bool isChair) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isChairKey, isChair);
  }

  Future<bool?> getIsChair() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isChairKey);
  }

  Future<void> saveIsCashier(bool isCashier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isCashierKey, isCashier);
  }

  Future<bool?> getIsCashier() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isCashierKey);
  }

  Future<void> saveSyncTime(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_syncTimeKey, minutes);
  }

  Future<int> getSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_syncTimeKey) ?? 15; // Default to 15 mins
  }

  Future<void> saveShopModel(String shopModelJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_shopModelKey, shopModelJson);
  }

  Future<String?> getShopModel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_shopModelKey);
  }

  Future<int?> getBranchId() async {
    try {
      final shopModelJson = await getShopModel();
      if (shopModelJson == null || shopModelJson.isEmpty) return null;
      final decoded = jsonDecode(shopModelJson);
      if (decoded is Map<String, dynamic>) {
        final id = decoded['id'];
        if (id is int) return id;
        if (id is num) return id.toInt();
        if (id is String) return int.tryParse(id);
      }
    } catch (_) {}
    return null;
  }

  Future<void> deleteToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_modeKey);
    await prefs.remove(_isChairKey);
    await prefs.remove(_isCashierKey);
    await prefs.remove(_syncTimeKey);
    await prefs.remove(_shopModelKey);
  }
}
