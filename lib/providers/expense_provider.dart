import 'dart:async';
import 'package:flutter/material.dart';
import 'package:myapp/models/expense_model.dart';
import 'package:myapp/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

class ExpenseProvider with ChangeNotifier {
  FirestoreService? _firestoreService;
  StreamSubscription? _expenseSubscription;

  String? _userId;
  String? get userId => _userId;

  List<Expense> _expenses;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime _selectedDate = DateTime.now();

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime get selectedDate => _selectedDate;

  List<Expense> get filteredExpenses {
    return _expenses.where((expense) {
      return expense.date.month == _selectedDate.month &&
          incomeProviderSelectedYear(expense.date);
    }).toList();
  }

  bool incomeProviderSelectedYear(DateTime date) =>
      date.year == _selectedDate.year;

  List<Expense> get filteredExpensesWithReference {
    final filtered = filteredExpenses;

    // Check if there is any 'nafta' expense in the current filtered month
    final hasFuelInMonth = filtered.any((e) => e.type == ExpenseType.nafta);

    if (!hasFuelInMonth) {
      // Find the absolute latest fuel expense regardless of month
      try {
        final latestFuel = _expenses.firstWhere(
          (e) => e.type == ExpenseType.nafta,
        );
        return [...filtered, latestFuel];
      } catch (_) {
        // No fuel expenses at all
      }
    }

    return filtered;
  }

  ExpenseProvider(
    this._userId, {
    FirestoreService? firestoreService,
    List<Expense> initialExpenses = const [],
  }) : _firestoreService = firestoreService,
       _expenses = List<Expense>.from(initialExpenses) {
    if (_userId != null && initialExpenses.isEmpty) {
      fetchExpenses();
    }
  }

  FirestoreService _getFirestoreService() {
    return _firestoreService ??= FirestoreService();
  }

  void setUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    unawaited(_expenseSubscription?.cancel());
    _expenseSubscription = null;
    _expenses = [];
    _isLoading = newUserId != null && newUserId.isNotEmpty;
    _errorMessage = null;
    notifyListeners();
    if (_isLoading) fetchExpenses();
  }

  /// Obtenemos el último gasto de tipo 'nafta' para un vehículo específico
  Expense? getLatestFuelExpense(String vehicleId) {
    try {
      return _expenses.firstWhere(
        (e) => e.vehicleId == vehicleId && e.type == ExpenseType.nafta,
      );
    } catch (_) {
      return null;
    }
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

  void fetchExpenses() {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _expenseSubscription?.cancel();
    _expenseSubscription = _getFirestoreService()
        .collectionStream(
          path: 'expenses',
          builder: (data, documentId) {
            final doc = {if (data != null) ...data, 'id': documentId};
            return Expense.fromJson(doc);
          },
          queryBuilder: (query) => query.where('userId', isEqualTo: userId),
        )
        .listen(
          (expenses) {
            if (_userId != userId) return;
            _expenses = expenses..sort((a, b) => b.date.compareTo(a.date));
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

  Future<void> addExpense(Expense expense) async {
    try {
      final currentId = expense.id;
      final id = currentId == null || currentId.trim().isEmpty
          ? const Uuid().v4()
          : currentId;
      await _getFirestoreService().setDocument(
        'expenses',
        id,
        expense.copyWith(id: id).toJson(),
      );
      clearError();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> updateExpense(Expense expense) async {
    try {
      final id = FirestoreService.requireDocumentId(
        expense.id,
        collectionPath: 'expenses',
      );
      await _getFirestoreService().updateDocument(
        'expenses',
        id,
        expense.toJson(),
      );
      clearError();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> deleteExpense(Expense expense) async {
    try {
      final id = FirestoreService.requireDocumentId(
        expense.id,
        collectionPath: 'expenses',
      );
      await _getFirestoreService().deleteDocument('expenses', id);
      clearError();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  @override
  void dispose() {
    unawaited(_expenseSubscription?.cancel());
    super.dispose();
  }
}
