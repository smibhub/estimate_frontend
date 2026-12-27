import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';

class StorageService {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  SharedPreferences? _prefs;

  Future<void> _initPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> saveToken(String token) async {
    try {
      await _secureStorage.write(key: AppConstants.tokenKey, value: token);
    } catch (_) {
      await _initPrefs();
      await _prefs?.setString(AppConstants.tokenKey, token);
    }
  }

  Future<String?> getToken() async {
    try {
      final token = await _secureStorage.read(key: AppConstants.tokenKey);
      if (token != null && token.isNotEmpty) return token;
    } catch (_) {}

    await _initPrefs();
    return _prefs?.getString(AppConstants.tokenKey);
  }

  Future<void> saveUserJson(String userJson) async {
    await _initPrefs();
    await _prefs?.setString(AppConstants.userKey, userJson);
  }

  Future<String?> getUserJson() async {
    await _initPrefs();
    return _prefs?.getString(AppConstants.userKey);
  }

  Future<void> clearAuth() async {
    try {
      await _secureStorage.delete(key: AppConstants.tokenKey);
    } catch (_) {}

    await _initPrefs();
    await _prefs?.remove(AppConstants.tokenKey);
    await _prefs?.remove(AppConstants.userKey);
  }

  Future<void> saveCustomBaseUrl(String url) async {
    await _initPrefs();
    await _prefs?.setString(AppConstants.customBaseUrlKey, url);
  }

  Future<String?> getCustomBaseUrl() async {
    await _initPrefs();
    return _prefs?.getString(AppConstants.customBaseUrlKey);
  }
}

