import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:myapp/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

class VehicleProvider with ChangeNotifier {
  final FirestoreService _firestoreService;
  StreamSubscription? _vehicleSubscription;

  String? _userId;
  String? get userId => _userId;

  List<Vehicle> _vehicles;
  Vehicle? _selectedVehicle;
  bool _isLoading = false;

  List<Vehicle> get vehicles => _vehicles;
  Vehicle? get selectedVehicle => _selectedVehicle;
  bool get isLoading => _isLoading;

  VehicleProvider(
    this._userId, {
    FirestoreService? firestoreService,
    List<Vehicle> initialVehicles = const [],
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _vehicles = List<Vehicle>.from(initialVehicles) {
    if (_userId?.isNotEmpty == true) {
      if (initialVehicles.isEmpty) fetchVehicles();
    }
  }

  void setUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    unawaited(_vehicleSubscription?.cancel());
    _vehicleSubscription = null;
    _vehicles = [];
    _selectedVehicle = null;
    _isLoading = newUserId != null && newUserId.isNotEmpty;
    notifyListeners();
    if (_isLoading) fetchVehicles();
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void fetchVehicles() {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    _setLoading(true);
    unawaited(_vehicleSubscription?.cancel());
    _vehicleSubscription = _firestoreService
        .collectionStream(
          path: 'vehicles',
          builder: (data, documentId) {
            final doc = {'id': documentId, ...?data};
            return Vehicle.fromJson(doc);
          },
          queryBuilder: (query) => query.where('userId', isEqualTo: userId),
        )
        .listen(
          (vehicles) {
            if (_userId != userId) return;
            _vehicles = vehicles;
            if (_vehicles.isEmpty) {
              _selectedVehicle = null;
            } else if (_selectedVehicle == null) {
              _selectedVehicle = _vehicles.first;
            } else {
              _selectedVehicle = _vehicles.firstWhere(
                (v) => v.id == _selectedVehicle!.id,
                orElse: () => _vehicles.first,
              );
            }
            _setLoading(false);
            notifyListeners();
          },
          onError: (error) {
            if (_userId != userId) return;
            _setLoading(false);
            notifyListeners();
          },
        );
  }

  void setSelectedVehicleId(String vehicleId) {
    try {
      _selectedVehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
    } catch (e) {
      _selectedVehicle = null;
    }
    notifyListeners();
  }

  Future<void> addVehicle(Vehicle vehicle) async {
    final id = vehicle.id;
    final documentId = id == null || id.trim().isEmpty ? const Uuid().v4() : id;
    await _firestoreService.setDocument(
      'vehicles',
      documentId,
      vehicle.copyWith(id: documentId).toJson(),
    );
  }

  Future<void> updateVehicle(Vehicle vehicle) async {
    final id = FirestoreService.requireDocumentId(
      vehicle.id,
      collectionPath: 'vehicles',
    );
    await _firestoreService.updateDocument('vehicles', id, vehicle.toJson());
  }

  Future<void> deleteVehicle(Vehicle vehicle) async {
    final id = FirestoreService.requireDocumentId(
      vehicle.id,
      collectionPath: 'vehicles',
    );
    await _firestoreService.deleteDocument('vehicles', id);
  }

  void clear() {
    setUserId(null);
  }

  @override
  void dispose() {
    unawaited(_vehicleSubscription?.cancel());
    super.dispose();
  }
}
