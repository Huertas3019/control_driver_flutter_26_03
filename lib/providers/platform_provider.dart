import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:myapp/models/platform_model.dart';
import 'package:myapp/services/firestore_service.dart';
import 'dart:developer' as developer; // Import for logging
import 'package:uuid/uuid.dart';

class PlatformProvider with ChangeNotifier {
  final FirestoreService _firestoreService;
  StreamSubscription? _platformSubscription;

  String? _userId;
  String? get userId => _userId;

  List<Platform> _platforms;
  bool _isLoading = false;
  String? _errorMessage;

  List<Platform> get platforms => _platforms;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  PlatformProvider(
    this._userId, {
    FirestoreService? firestoreService,
    List<Platform> initialPlatforms = const [],
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _platforms = List<Platform>.from(initialPlatforms) {
    developer.log(
      'PlatformProvider initialized with userId: $_userId',
      name: 'PlatformProvider',
    );
    if (_userId != null && _userId!.isNotEmpty) {
      if (initialPlatforms.isEmpty) fetchPlatforms();
    }
  }

  void setUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    unawaited(_platformSubscription?.cancel());
    _platformSubscription = null;
    _platforms = [];
    _errorMessage = null;
    _isLoading = newUserId != null && newUserId.isNotEmpty;
    notifyListeners();
    if (_isLoading) fetchPlatforms();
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

  void fetchPlatforms() {
    final userId = _userId;
    if (userId == null || userId.isEmpty) {
      developer.log(
        'fetchPlatforms called with null userId. Aborting.',
        name: 'PlatformProvider',
      );
      return;
    }
    developer.log(
      'Fetching platforms for userId: $_userId',
      name: 'PlatformProvider',
    );
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _platformSubscription?.cancel();
    _platformSubscription = _firestoreService
        .collectionStream(
          path: 'platforms',
          builder: (data, documentId) {
            final doc = {...?data, 'id': documentId};
            developer.log(
              'Building platform from doc: $doc',
              name: 'PlatformProvider',
            );
            return Platform.fromJson(doc);
          },
          queryBuilder: (query) => query.where('userId', isEqualTo: userId),
        )
        .listen(
          (platforms) {
            if (_userId != userId) return;
            _platforms = platforms..sort((a, b) => a.name.compareTo(b.name));
            _isLoading = false;
            _errorMessage = null;
            developer.log(
              'Platforms fetched successfully. Count: ${_platforms.length}',
              name: 'PlatformProvider',
            );
            notifyListeners();
          },
          onError: (error) {
            if (_userId != userId) return;
            _isLoading = false;
            _errorMessage = _formatError(error);
            developer.log(
              'Error fetching platforms: $error',
              name: 'PlatformProvider',
              level: 900,
            );
            notifyListeners();
          },
        );
  }

  Future<void> addPlatform(Platform platform) async {
    developer.log(
      'Adding platform: ${platform.name} for userId: ${platform.userId}',
      name: 'PlatformProvider',
    );
    try {
      final currentId = platform.id;
      final id = currentId == null || currentId.trim().isEmpty
          ? const Uuid().v4()
          : currentId;
      await _firestoreService.setDocument(
        'platforms',
        id,
        platform.copyWith(id: id).toJson(),
      );
      clearError();
    } catch (error) {
      _errorMessage = _formatError(error);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updatePlatform(Platform platform) async {
    developer.log(
      'Updating platform: ${platform.id} - ${platform.name}',
      name: 'PlatformProvider',
    );
    try {
      final id = FirestoreService.requireDocumentId(
        platform.id,
        collectionPath: 'platforms',
      );
      await _firestoreService.updateDocument(
        'platforms',
        id,
        platform.toJson(),
      );
      clearError();
    } catch (error) {
      _errorMessage = _formatError(error);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deletePlatform(String platformId) async {
    developer.log(
      'Deleting platform with id: $platformId',
      name: 'PlatformProvider',
    );
    try {
      final id = FirestoreService.requireDocumentId(
        platformId,
        collectionPath: 'platforms',
      );
      await _firestoreService.deleteDocument('platforms', id);
      clearError();
    } catch (error) {
      _errorMessage = _formatError(error);
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    unawaited(_platformSubscription?.cancel());
    super.dispose();
  }
}
