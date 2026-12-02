import 'package:flutter/foundation.dart';
import 'package:myapp/models/maintenance_model.dart';
import 'package:myapp/services/firestore_service.dart';

class MaintenanceProvider with ChangeNotifier {
  final FirestoreService _firestoreService;
  List<Maintenance> _maintenances = [];
  bool _isLoading = false;
  String? _userId;

  List<Maintenance> get maintenances => _maintenances;
  bool get isLoading => _isLoading;
  String? get userId => _userId;

  MaintenanceProvider(this._userId, {FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService() {
    if (_userId != null) {
      fetchMaintenances();
    }
  }

  void updateUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    _maintenances = [];
    _isLoading = newUserId != null;
    notifyListeners();
    if (newUserId != null) {
      fetchMaintenances();
    }
  }

  Future<void> fetchMaintenances() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      _isLoading = true;
      notifyListeners();
      final maintenances = await _firestoreService.getCollection(
        path: 'maintenances',
        builder: (data, documentId) =>
            Maintenance.fromMap(data ?? const {}, documentId),
        queryBuilder: (query) => query.where('userId', isEqualTo: userId),
      );
      if (_userId != userId) return;
      _maintenances = maintenances;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      if (_userId == userId) {
        _isLoading = false;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> addMaintenance(Maintenance maintenance) async {
    try {
      await _firestoreService.setDocument(
        'maintenances',
        maintenance.id,
        maintenance.toMap(),
      );
      _maintenances.add(maintenance);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateMaintenance(Maintenance maintenance) async {
    try {
      await _firestoreService.updateDocument(
        'maintenances',
        maintenance.id,
        maintenance.toMap(),
      );
      final index = _maintenances.indexWhere((m) => m.id == maintenance.id);
      if (index != -1) {
        _maintenances[index] = maintenance;
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteMaintenance(String id) async {
    try {
      await _firestoreService.deleteDocument('maintenances', id);
      _maintenances.removeWhere((m) => m.id == id);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }
}
