import 'dart:async';
import 'package:flutter/material.dart';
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

  List<Platform> get platforms => _platforms;
  bool get isLoading => _isLoading;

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
    if (_userId != null) {
      if (initialPlatforms.isEmpty) fetchPlatforms();
    }
  }

  void setUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    unawaited(_platformSubscription?.cancel());
    _platformSubscription = null;
    _platforms = [];
    _isLoading = newUserId != null && newUserId.isNotEmpty;
    notifyListeners();
    if (_isLoading) fetchPlatforms();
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
    notifyListeners();

    _platformSubscription?.cancel();
    _platformSubscription = _firestoreService
        .collectionStream(
          path: 'platforms',
          builder: (data, documentId) {
            final doc = {if (data != null) ...data, 'id': documentId};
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
            developer.log(
              'Platforms fetched successfully. Count: ${_platforms.length}',
              name: 'PlatformProvider',
            );
            notifyListeners();
          },
          onError: (error) {
            if (_userId != userId) return;
            _isLoading = false;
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
    final id = platform.id ?? const Uuid().v4();
    await _firestoreService.setDocument(
      'platforms',
      id,
      platform.copyWith(id: id).toJson(),
    );
  }

  Future<void> updatePlatform(Platform platform) async {
    developer.log(
      'Updating platform: ${platform.id} - ${platform.name}',
      name: 'PlatformProvider',
    );
    await _firestoreService.updateDocument(
      'platforms',
      platform.id!,
      platform.toJson(),
    );
  }

  Future<void> deletePlatform(String platformId) async {
    developer.log(
      'Deleting platform with id: $platformId',
      name: 'PlatformProvider',
    );
    await _firestoreService.deleteDocument('platforms', platformId);
  }

  @override
  void dispose() {
    unawaited(_platformSubscription?.cancel());
    super.dispose();
  }
}
