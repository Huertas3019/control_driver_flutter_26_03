import 'package:flutter/foundation.dart';
import 'package:myapp/models/maintenance_model.dart';
import 'package:myapp/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

class MaintenanceProvider with ChangeNotifier {
  final FirestoreService _firestoreService;
  List<Maintenance> _maintenances = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _userId;

  List<Maintenance> get maintenances => _maintenances;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get userId => _userId;

  MaintenanceProvider(this._userId, {FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService() {
    if (_userId != null && _userId!.isNotEmpty) {
      fetchMaintenances();
    }
  }

  void setUserId(String? newUserId) => updateUserId(newUserId);

  void updateUserId(String? newUserId) {
    final normalized = (newUserId != null && newUserId.isNotEmpty)
        ? newUserId
        : null;
    if (_userId == normalized) return;
    _userId = normalized;
    _maintenances = [];
    _errorMessage = null;
    _isLoading = normalized != null;
    notifyListeners();
    if (normalized != null) {
      fetchMaintenances();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  String _formatError(Object error) {
    final message = error.toString();
    if (message.contains('permission-denied') ||
        message.contains('PERMISSION_DENIED')) {
      return 'No tienes permiso para realizar esta operación.';
    }
    if (message.contains('network') || message.contains('UNAVAILABLE')) {
      return 'No hay conexión. Revisa tu red e intenta nuevamente.';
    }
    return 'No fue posible completar la operación. Intenta nuevamente.';
  }

  Future<void> fetchMaintenances() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    try {
      _isLoading = true;
      _errorMessage = null;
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
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      if (_userId == userId) {
        _isLoading = false;
        _errorMessage = _formatError(e);
        notifyListeners();
      }
    }
  }

  Future<void> addMaintenance(Maintenance maintenance) async {
    try {
      final id = maintenance.id.trim().isEmpty
          ? const Uuid().v4()
          : maintenance.id;
      final item = Maintenance(
        id: id,
        userId: maintenance.userId,
        vehicleId: maintenance.vehicleId,
        description: maintenance.description,
        lastMaintenanceKm: maintenance.lastMaintenanceKm,
        intervalKm: maintenance.intervalKm,
      );
      await _firestoreService.setDocument('maintenances', id, item.toMap());
      _maintenances.add(item);
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = _formatError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateMaintenance(Maintenance maintenance) async {
    try {
      final id = FirestoreService.requireDocumentId(
        maintenance.id,
        collectionPath: 'maintenances',
      );
      await _firestoreService.updateDocument(
        'maintenances',
        id,
        maintenance.toMap(),
      );
      final index = _maintenances.indexWhere((m) => m.id == id);
      if (index != -1) {
        _maintenances[index] = maintenance;
      }
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = _formatError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteMaintenance(String id) async {
    try {
      final validId = FirestoreService.requireDocumentId(
        id,
        collectionPath: 'maintenances',
      );
      await _firestoreService.deleteDocument('maintenances', validId);
      _maintenances.removeWhere((m) => m.id == validId);
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = _formatError(e);
      notifyListeners();
      rethrow;
    }
  }
}
