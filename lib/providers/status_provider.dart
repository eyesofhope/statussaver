import 'package:flutter/material.dart';
import '../models/status_item.dart';
import '../services/storage_service.dart';

class StatusProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasPermission = false;
  bool get hasPermission => _hasPermission;

  List<StatusItem> _recentStatuses = [];
  List<StatusItem> get recentStatuses => _recentStatuses;

  List<StatusItem> _savedStatuses = [];
  List<StatusItem> get savedStatuses => _savedStatuses;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  StatusProvider() {
    _init();
  }

  Future<void> _init() async {
    await checkPermission();
    if (_hasPermission) {
      await fetchAllStatuses();
    } else {
      await fetchSavedStatuses(); // We can still show saved ones
    }
  }

  Future<void> checkPermission() async {
    _hasPermission = await _storageService.hasWhatsappAccess();
    notifyListeners();
  }

  Future<void> requestPermission() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _storageService.requestWhatsappAccess();
    if (result) {
      _hasPermission = true;
      await fetchAllStatuses();
    } else {
      _errorMessage = "Permission denied. Please grant access to view statuses.";
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchAllStatuses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _recentStatuses = await _storageService.getRecentStatuses();
      _savedStatuses = await _storageService.getSavedStatuses();
    } catch (e) {
      _errorMessage = "Failed to load statuses: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchRecentStatuses() async {
    if (!_hasPermission) return;
    _isLoading = true;
    notifyListeners();
    _recentStatuses = await _storageService.getRecentStatuses();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchSavedStatuses() async {
    _isLoading = true;
    notifyListeners();
    _savedStatuses = await _storageService.getSavedStatuses();
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> saveStatus(StatusItem item) async {
    final resultPath = await _storageService.saveStatus(item);
    if (resultPath != null) {
      // Refresh saved list
      await fetchSavedStatuses();
      return true;
    }
    return false;
  }

  Future<bool> deleteStatus(StatusItem item) async {
    final success = await _storageService.deleteStatus(item);
    if (success) {
      _savedStatuses.removeWhere((el) => el.uri == item.uri || el.localPath == item.localPath);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> shareStatus(StatusItem item) async {
    await _storageService.shareStatus(item);
  }
}
