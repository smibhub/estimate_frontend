import 'package:flutter/material.dart';
import '../data/models/client_model.dart';
import '../data/services/api_service.dart';

class ClientProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<ClientModel> _clients = [];
  bool _isLoading = false;
  String? _errorMessage;

  ClientProvider(this._apiService);

  List<ClientModel> get clients => _clients;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchClients({String search = ''}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _clients = await _apiService.getClients(search: search);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ClientModel?> createClient({
    required String name,
    String email = '',
    String address = '',
    String phone = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = await _apiService.createClient(
        name: name,
        email: email,
        address: address,
        phone: phone,
      );
      _clients.insert(0, client);
      _isLoading = false;
      notifyListeners();
      return client;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateClient({
    required String id,
    required String name,
    String email = '',
    String address = '',
    String phone = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _apiService.updateClient(
        id: id,
        name: name,
        email: email,
        address: address,
        phone: phone,
      );

      final index = _clients.indexWhere((c) => c.id == id);
      if (index != -1) {
        _clients[index] = updated;
      }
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

  Future<bool> deleteClient(String id) async {
    try {
      await _apiService.deleteClient(id);
      _clients.removeWhere((c) => c.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}

