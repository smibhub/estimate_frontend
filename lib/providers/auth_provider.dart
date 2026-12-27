import 'dart:convert';
import 'package:flutter/material.dart';
import '../data/models/user_model.dart';
import '../data/services/api_service.dart';
import '../data/services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAuthenticated = false;

  AuthProvider(this._apiService, this._storageService) {
    _tryAutoLogin();
  }

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _isAuthenticated;

  Future<void> _tryAutoLogin() async {
    final token = await _storageService.getToken();
    if (token != null && token.isNotEmpty) {
      final userJson = await _storageService.getUserJson();
      if (userJson != null) {
        try {
          _currentUser = UserModel.fromJson(jsonDecode(userJson));
          _isAuthenticated = true;
          notifyListeners();
        } catch (_) {}
      }

      // Refresh profile in background
      try {
        final profile = await _apiService.getProfile();
        _currentUser = profile;
        await _storageService.saveUserJson(jsonEncode(profile.toJson()));
        _isAuthenticated = true;
        notifyListeners();
      } catch (_) {
        if (_currentUser == null) {
          _isAuthenticated = false;
          notifyListeners();
        }
      }
    }
  }

  Future<bool> signup({
    required String companyName,
    required String email,
    required String password,
    String address = '',
    String phone = '',
    String currency = 'INR',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.signup(
        companyName: companyName,
        email: email,
        password: password,
        address: address,
        phone: phone,
        currency: currency,
      );

      final token = res['token'] as String;
      final user = UserModel.fromJson(res['user']);

      await _storageService.saveToken(token);
      await _storageService.saveUserJson(jsonEncode(user.toJson()));

      _currentUser = user;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.login(email: email, password: password);
      final token = res['token'] as String;
      final user = UserModel.fromJson(res['user']);

      await _storageService.saveToken(token);
      await _storageService.saveUserJson(jsonEncode(user.toJson()));

      _currentUser = user;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({
    required String companyName,
    required String address,
    required String phone,
    required String currency,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _apiService.updateProfile(
        companyName: companyName,
        address: address,
        phone: phone,
        currency: currency,
      );

      _currentUser = updated;
      await _storageService.saveUserJson(jsonEncode(updated.toJson()));
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _storageService.clearAuth();
    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

