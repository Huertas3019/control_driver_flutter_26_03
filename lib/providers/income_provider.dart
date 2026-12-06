import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

class IncomeProvider with ChangeNotifier {
  FirestoreService? _firestoreService;
  StreamSubscription? _incomeSubscription;

  String? _userId;
  String? get userId => _userId;

  List<Income> _incomes;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime _selectedDate = DateTime.now();

  List<Income> get incomes => _incomes;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime get selectedDate => _selectedDate;

  Income? get activeIncome {
    for (final income in _incomes) {
      if (!income.isCompleted) return income;
    }
    return null;
  }

  List<Income> get filteredIncomes {
    return _incomes.where((income) {
      return income.date.month == _selectedDate.month &&
          income.date.year == _selectedDate.year;
    }).toList();
  }

  IncomeProvider(
    this._userId, {
    FirestoreService? firestoreService,
    List<Income> initialIncomes = const [],
  }) : _firestoreService = firestoreService,
       _incomes = List<Income>.from(initialIncomes) {
    if (_userId != null && initialIncomes.isEmpty) {
      fetchIncomes();
    }
  }

  FirestoreService _getFirestoreService() {
    return _firestoreService ??= FirestoreService();
  }

  void setUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    unawaited(_incomeSubscription?.cancel());
    _incomeSubscription = null;
    _incomes = [];
    _isLoading = newUserId != null && newUserId.isNotEmpty;
    _errorMessage = null;
    notifyListeners();
    if (_isLoading) fetchIncomes();
  }

  void updateFilter(DateTime newDate) {
    _selectedDate = newDate;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  String _formatError(Object error) {
    final message = error.toString();
    if (message.contains('Ya tienes una jornada en curso')) {
      return 'Ya tienes una jornada en curso.';
    }
    if (message.contains('permission-denied') ||
        message.contains('PERMISSION_DENIED')) {
      return 'No tienes permiso para realizar esta operación.';
    }
    if (message.contains('network') || message.contains('UNAVAILABLE')) {
      return 'No hay conexión. Revisa tu red e intenta nuevamente.';
    }
    return 'No fue posible completar la operación. Intenta nuevamente.';
  }

  void _setError(Object error) {
    _errorMessage = _formatError(error);
    _isLoading = false;
    notifyListeners();
  }

  void fetchIncomes() {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _incomeSubscription?.cancel();
    _incomeSubscription = _getFirestoreService()
        .collectionStream(
          path: 'incomes',
          builder: (data, documentId) {
            final doc = {...?data, 'id': documentId};
            return Income.fromJson(doc);
          },
          queryBuilder: (query) => query.where('userId', isEqualTo: userId),
        )
        .listen(
          (incomes) {
            if (_userId != userId) return;
            _incomes = incomes..sort((a, b) => b.date.compareTo(a.date));
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (error) {
            if (_userId != userId) return;
            _setError(error);
          },
        );
  }

  Future<void> addIncome(Income income) async {
    // Check if there is already an active session to prevent duplicates
    final hasActive = _incomes.any((i) => !i.isCompleted);
    if (hasActive && !income.isCompleted) {
      const error = 'Ya tienes una jornada en curso.';
      _setError(error);
      throw Exception(error);
    }
    try {
      final currentId = income.id;
      final id = currentId == null || currentId.trim().isEmpty
          ? const Uuid().v4()
          : currentId;
      await _getFirestoreService().setDocument(
        'incomes',
        id,
        income.copyWith(id: id).toJson(),
      );
      clearError();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> updateIncome(Income income) async {
    try {
      final id = FirestoreService.requireDocumentId(
        income.id,
        collectionPath: 'incomes',
      );
      await _getFirestoreService().updateDocument(
        'incomes',
        id,
        income.toJson(),
      );
      clearError();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> deleteIncome(Income income) async {
    try {
      final id = FirestoreService.requireDocumentId(
        income.id,
        collectionPath: 'incomes',
      );
      await _getFirestoreService().deleteDocument('incomes', id);
      clearError();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  @override
  void dispose() {
    unawaited(_incomeSubscription?.cancel());
    super.dispose();
  }
}
