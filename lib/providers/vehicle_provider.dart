import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:myapp/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

class VehicleProvider with ChangeNotifier {
  static const String allVehiclesId = '__all_vehicles__';

  final FirestoreService _firestoreService;
  StreamSubscription? _vehicleSubscription;

  String? _userId;
  String? get userId => _userId;

  List<Vehicle> _vehicles;
  Vehicle? _selectedVehicle;
  bool _isAllVehiclesSelected = false;
  bool _isLoading = false;

  List<Vehicle> get vehicles => _vehicles;
  Vehicle? get selectedVehicle => _selectedVehicle;
  bool get isAllVehiclesSelected => _isAllVehiclesSelected;
  String? get selectedVehicleId =>
      _isAllVehiclesSelected ? null : _selectedVehicle?.id;
  bool get isLoading => _isLoading;

  VehicleProvider(
    this._userId, {
    FirestoreService? firestoreService,
    List<Vehicle> initialVehicles = const [],
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _vehicles = List<Vehicle>.from(initialVehicles) {
    if (_vehicles.isNotEmpty) {
      _selectedVehicle = _vehicles.first;
    }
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
    _isAllVehiclesSelected = false;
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
              _isAllVehiclesSelected = false;
            } else if (_isAllVehiclesSelected) {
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

  void selectAllVehicles() {
    if (_isAllVehiclesSelected && _selectedVehicle == null) return;
    _isAllVehiclesSelected = true;
    _selectedVehicle = null;
    notifyListeners();
  }

  void setSelectedVehicleId(String? vehicleId) {
    if (vehicleId == null || vehicleId == allVehiclesId) {
      selectAllVehicles();
      return;
    }
    try {
      _selectedVehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
      _isAllVehiclesSelected = false;
    } catch (e) {
      _selectedVehicle = null;
    }
    notifyListeners();
  }

  bool matchesSelectedVehicle(String? vehicleId) {
    if (_isAllVehiclesSelected || _selectedVehicle == null) return true;
    return vehicleId == _selectedVehicle!.id;
  }

  String vehicleLabel(String? vehicleId) {
    if (vehicleId == null || vehicleId.isEmpty) return 'Sin vehículo';
    for (final v in _vehicles) {
      if (v.id == vehicleId) {
        return '${v.brand} ${v.model}'.trim();
      }
    }
    return 'Vehículo';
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
