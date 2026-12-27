import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/app_constants.dart';
import '../models/dashboard_stats_model.dart';
import '../models/estimate_model.dart';
import '../models/client_model.dart';
import '../models/user_model.dart';
import 'storage_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  final StorageService _storageService;
  final Completer<void> _baseUrlReady = Completer<void>();
  String _baseUrl = AppConstants.defaultBaseUrl;

  ApiService(this._storageService) {
    _initBaseUrl();
  }

  Future<void> _initBaseUrl() async {
    try {
      final customUrl = await _storageService.getCustomBaseUrl();
      if (customUrl != null && customUrl.isNotEmpty) {
        _baseUrl = customUrl;
      } else if (kIsWeb) {
        _baseUrl = 'http://localhost:8080/api/v1';
      } else {
        try {
          if (Platform.isAndroid) {
            _baseUrl = 'http://192.168.100.2:8080/api/v1';
          } else {
            _baseUrl = 'http://localhost:8080/api/v1';
          }
        } catch (_) {
          _baseUrl = 'http://localhost:8080/api/v1';
        }
      }
    } finally {
      if (!_baseUrlReady.isCompleted) {
        _baseUrlReady.complete();
      }
    }
  }

  Future<void> _ensureBaseUrlReady() => _baseUrlReady.future;

  void setBaseUrl(String url) {
    _baseUrl = url;
    _storageService.saveCustomBaseUrl(url);
  }

  String get baseUrl => _baseUrl;

  Future<Map<String, String>> _getHeaders({bool requiresAuth = true}) async {
    await _ensureBaseUrlReady();
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (requiresAuth) {
      final token = await _storageService.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  dynamic _handleResponse(http.Response response) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    String errorMsg = 'An error occurred (${response.statusCode})';
    if (body is Map && body.containsKey('error')) {
      errorMsg = body['error'];
    }
    throw ApiException(errorMsg, statusCode: response.statusCode);
  }

  // --- Auth APIs ---

  Future<Map<String, dynamic>> signup({
    required String companyName,
    required String email,
    required String password,
    String address = '',
    String phone = '',
    String currency = 'INR',
  }) async {
    final url = Uri.parse('$_baseUrl/auth/signup');
    final response = await http.post(
      url,
      headers: await _getHeaders(requiresAuth: false),
      body: jsonEncode({
        'company_name': companyName,
        'email': email,
        'password': password,
        'address': address,
        'phone': phone,
        'currency': currency,
      }),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$_baseUrl/auth/login');
    final response = await http.post(
      url,
      headers: await _getHeaders(requiresAuth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    return _handleResponse(response);
  }

  Future<UserModel> getProfile() async {
    final url = Uri.parse('$_baseUrl/profile');
    final response = await http.get(url, headers: await _getHeaders());
    final data = _handleResponse(response);
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateProfile({
    required String companyName,
    required String address,
    required String phone,
    required String currency,
  }) async {
    final url = Uri.parse('$_baseUrl/profile');
    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'company_name': companyName,
        'address': address,
        'phone': phone,
        'currency': currency,
      }),
    );
    final data = _handleResponse(response);
    return UserModel.fromJson(data);
  }

  // --- Clients APIs ---

  Future<List<ClientModel>> getClients({String search = ''}) async {
    final query =
        search.isNotEmpty ? '?search=${Uri.encodeComponent(search)}' : '';
    final url = Uri.parse('$_baseUrl/clients$query');
    final response = await http.get(url, headers: await _getHeaders());
    final data = _handleResponse(response);

    if (data is List) {
      return data.map((e) => ClientModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<ClientModel> createClient({
    required String name,
    String email = '',
    String address = '',
    String phone = '',
  }) async {
    final url = Uri.parse('$_baseUrl/clients');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'address': address,
        'phone': phone,
      }),
    );
    final data = _handleResponse(response);
    return ClientModel.fromJson(data);
  }

  Future<ClientModel> updateClient({
    required String id,
    required String name,
    String email = '',
    String address = '',
    String phone = '',
  }) async {
    final url = Uri.parse('$_baseUrl/clients/$id');
    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'address': address,
        'phone': phone,
      }),
    );
    final data = _handleResponse(response);
    return ClientModel.fromJson(data);
  }

  Future<void> deleteClient(String id) async {
    final url = Uri.parse('$_baseUrl/clients/$id');
    final response = await http.delete(url, headers: await _getHeaders());
    _handleResponse(response);
  }

  // --- Estimates APIs ---

  Future<String> getNextEstimateNumber() async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/estimates/next-number');
    final response = await http.get(url, headers: await _getHeaders());
    final data = _handleResponse(response);
    return data['estimate_number'] ?? 'EST-0001';
  }

  Future<List<EstimateModel>> getEstimates(
      {String status = '', String search = ''}) async {
    await _ensureBaseUrlReady();
    final params = <String>[];
    if (status.isNotEmpty) params.add('status=${Uri.encodeComponent(status)}');
    if (search.isNotEmpty) params.add('search=${Uri.encodeComponent(search)}');

    final queryString = params.isNotEmpty ? '?${params.join('&')}' : '';
    final url = Uri.parse('$_baseUrl/estimates$queryString');

    final response = await http.get(url, headers: await _getHeaders());
    final data = _handleResponse(response);

    if (data is List) {
      return data.map((e) => EstimateModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<EstimateModel> getEstimate(String id) async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/estimates/$id');
    final response = await http.get(url, headers: await _getHeaders());
    final data = _handleResponse(response);
    return EstimateModel.fromJson(data);
  }

  Future<EstimateModel> createEstimate(
      Map<String, dynamic> estimateData) async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/estimates');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(estimateData),
    );
    final data = _handleResponse(response);
    return EstimateModel.fromJson(data);
  }

  Future<EstimateModel> updateEstimate(
      String id, Map<String, dynamic> estimateData) async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/estimates/$id');
    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(estimateData),
    );
    final data = _handleResponse(response);
    return EstimateModel.fromJson(data);
  }

  Future<void> updateEstimateStatus(String id, String status) async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/estimates/$id/status');
    final response = await http.patch(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({'status': status}),
    );
    _handleResponse(response);
  }

  Future<void> deleteEstimate(String id) async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/estimates/$id');
    final response = await http.delete(url, headers: await _getHeaders());
    _handleResponse(response);
  }

  Future<DashboardStatsModel> getDashboardStats() async {
    await _ensureBaseUrlReady();
    final url = Uri.parse('$_baseUrl/dashboard/stats');
    final response = await http.get(url, headers: await _getHeaders());
    final data = _handleResponse(response);
    return DashboardStatsModel.fromJson(data);
  }
}
