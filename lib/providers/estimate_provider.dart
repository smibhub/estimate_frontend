import 'package:flutter/material.dart';
import '../data/models/dashboard_stats_model.dart';
import '../data/models/estimate_model.dart';
import '../data/services/api_service.dart';

class EstimateProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<EstimateModel> _estimates = [];
  DashboardStatsModel _stats = DashboardStatsModel();
  String _selectedStatusFilter = 'All';
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  EstimateProvider(this._apiService);

  List<EstimateModel> get estimates => _estimates;
  DashboardStatsModel get stats => _stats;
  String get selectedStatusFilter => _selectedStatusFilter;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setFilter(String status) {
    _selectedStatusFilter = status;
    fetchEstimates();
  }

  void setSearch(String query) {
    _searchQuery = query;
    fetchEstimates();
  }

  Future<void> fetchDashboardStats() async {
    try {
      _stats = await _apiService.getDashboardStats();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchEstimates() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final statusParam = _selectedStatusFilter == 'All' ? '' : _selectedStatusFilter;
      _estimates = await _apiService.getEstimates(
        status: statusParam,
        search: _searchQuery,
      );
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> getNextEstimateNumber() async {
    try {
      return await _apiService.getNextEstimateNumber();
    } catch (_) {
      return 'EST-0001';
    }
  }

  Future<EstimateModel?> createEstimate(Map<String, dynamic> estimateData) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newEst = await _apiService.createEstimate(estimateData);
      _estimates.insert(0, newEst);
      await fetchDashboardStats();
      await fetchEstimates();
      _isLoading = false;
      notifyListeners();
      return newEst;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<EstimateModel?> updateEstimate(String id, Map<String, dynamic> estimateData) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _apiService.updateEstimate(id, estimateData);
      final index = _estimates.indexWhere((e) => e.id == id);
      if (index != -1) {
        _estimates[index] = updated;
      }
      await fetchDashboardStats();
      await fetchEstimates();
      _isLoading = false;
      notifyListeners();
      return updated;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateStatus(String id, String newStatus) async {
    try {
      await _apiService.updateEstimateStatus(id, newStatus);
      final index = _estimates.indexWhere((e) => e.id == id);
      if (index != -1) {
        final current = _estimates[index];
        _estimates[index] = EstimateModel(
          id: current.id,
          userId: current.userId,
          clientId: current.clientId,
          client: current.client,
          estimateNumber: current.estimateNumber,
          estimateDate: current.estimateDate,
          expiryDate: current.expiryDate,
          subtotal: current.subtotal,
          taxTotal: current.taxTotal,
          totalAmount: current.totalAmount,
          currency: current.currency,
          status: newStatus,
          terms: current.terms,
          signatureSvg: current.signatureSvg,
          notes: current.notes,
          createdAt: current.createdAt,
          items: current.items,
        );
      }
      await fetchDashboardStats();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteEstimate(String id) async {
    try {
      await _apiService.deleteEstimate(id);
      _estimates.removeWhere((e) => e.id == id);
      await fetchDashboardStats();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}

