import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:myapp/models/expense_model.dart';
import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/models/vehicle_model.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  Future<void> _selectMonth(
    BuildContext context,
    ExpenseProvider expenseProvider,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: expenseProvider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      helpText: 'Seleccionar Mes',
    );
    if (picked != null && context.mounted) {
      expenseProvider.updateFilter(picked);
      context.read<IncomeProvider>().updateFilter(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final vehicleProvider = context.watch<VehicleProvider>();
    final expenses = expenseProvider.filteredExpensesWithReference
        .where((e) => vehicleProvider.matchesSelectedVehicle(e.vehicleId))
        .toList();
    final selectedDate = expenseProvider.selectedDate;
    final monthName = DateFormat('MMMM yyyy', 'es').format(selectedDate);
    final vehicleSubtitle = vehicleProvider.vehicles.length > 1
        ? (vehicleProvider.isAllVehiclesSelected
              ? ' · Todos los vehículos'
              : ' · ${vehicleProvider.vehicleLabel(vehicleProvider.selectedVehicleId)}')
        : '';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Movimientos y Gastos'),
            Text(
              '$monthName$vehicleSubtitle',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cambiar Mes',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => _selectMonth(context, expenseProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          if (expenseProvider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _ExpenseProviderErrorBanner(
                message: expenseProvider.errorMessage!,
                onRetry: () {
                  expenseProvider.clearError();
                  expenseProvider.fetchExpenses();
                },
              ),
            ),
          Expanded(
            child: expenseProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : expenses.isEmpty
                ? const Center(child: Text('No hay gastos en este mes.'))
                : ListView.builder(
                    itemCount: expenses.length,
                    itemBuilder: (context, index) {
                      final expense = expenses[index];
                      final isReference =
                          expense.date.month != selectedDate.month ||
                          expense.date.year != selectedDate.year;
                      final colorScheme = Theme.of(context).colorScheme;

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Stack(
                          children: [
                            if (isReference)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.secondaryContainer,
                                    borderRadius: const BorderRadius.only(
                                      bottomLeft: Radius.circular(8),
                                      topRight: Radius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    'ÚLTIMA CARGA',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  expense.category == 'Combustible'
                                      ? Icons.local_gas_station_rounded
                                      : expense.category == 'Mantenimiento'
                                      ? Icons.build_rounded
                                      : expense.category == 'Seguro'
                                      ? Icons.shield_rounded
                                      : Icons.receipt_long_rounded,
                                  color: colorScheme.primary,
                                  size: 24,
                                ),
                              ),
                              title: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  expense.category,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat(
                                      'dd/MM/yyyy',
                                    ).format(expense.date),
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color
                                          ?.withValues(alpha: 0.7),
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (expense.description != null &&
                                      expense.description!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      expense.description!,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.color
                                            ?.withValues(alpha: 0.6),
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if (expense.category == 'Combustible' &&
                                      expense.pricePerLiter != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Builder(
                                        builder: (context) {
                                          final vehicle = context
                                              .watch<VehicleProvider>()
                                              .vehicles
                                              .cast<Vehicle?>()
                                              .firstWhere(
                                                (v) =>
                                                    v?.id == expense.vehicleId,
                                                orElse: () => null,
                                              );

                                          if (vehicle != null &&
                                              vehicle.fuelEfficiency > 0) {
                                            final pricePerKm =
                                                expense.pricePerLiter! /
                                                vehicle.fuelEfficiency;
                                            return Text(
                                              'x KM: \$${pricePerKm.toStringAsFixed(2)}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: colorScheme.secondary,
                                                fontSize: 11,
                                              ),
                                            );
                                          }
                                          return const SizedBox.shrink();
                                        },
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '\$${expense.amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  PopupMenuButton<String>(
                                    tooltip: 'Opciones de gasto',
                                    icon: const Icon(Icons.more_vert, size: 22),
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showExpenseDialog(
                                          context,
                                          expenseProvider,
                                          expense: expense,
                                        );
                                      } else if (value == 'delete') {
                                        _confirmExpenseDelete(
                                          context,
                                          expenseProvider,
                                          expense,
                                        );
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: ListTile(
                                          leading: Icon(
                                            Icons.edit_rounded,
                                            color: colorScheme.primary,
                                          ),
                                          title: const Text('Editar'),
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: ListTile(
                                          leading: Icon(
                                            Icons.delete_outline_rounded,
                                            color: colorScheme.error,
                                          ),
                                          title: const Text('Eliminar'),
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showExpenseDialog(context, expenseProvider),
        tooltip: 'Agregar gasto',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showExpenseDialog(
    BuildContext context,
    ExpenseProvider provider, {
    Expense? expense,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => _ExpenseFormDialog(provider: provider, expense: expense),
    );
  }

  void _confirmExpenseDelete(
    BuildContext context,
    ExpenseProvider provider,
    Expense expense,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: const Text(
          '¿Deseas eliminar este gasto? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () async {
              try {
                await provider.deleteExpense(expense);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              } catch (_) {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.errorMessage ??
                          'No fue posible eliminar el gasto.',
                    ),
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                );
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

class _ExpenseFormDialog extends StatefulWidget {
  const _ExpenseFormDialog({required this.provider, this.expense});

  final ExpenseProvider provider;
  final Expense? expense;

  @override
  State<_ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<_ExpenseFormDialog> {
  static const List<String> _categories = [
    'Combustible',
    'Mantenimiento',
    'Seguro',
    'Impuestos',
    'Otros',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _odometerController;
  late final TextEditingController _litersController;
  String? _selectedCategory;
  String? _selectedVehicleId;
  late bool _isCashPayment;
  late DateTime _selectedDate;
  bool _isSubmitting = false;

  bool get _hasCategory => _selectedCategory != null;
  bool get _showLiters =>
      _selectedCategory == 'Combustible' || _selectedCategory == 'Otros';
  bool get _showOdometer =>
      _selectedCategory == 'Combustible' ||
      _selectedCategory == 'Mantenimiento' ||
      _selectedCategory == 'Otros';

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    final vehicleProvider = context.read<VehicleProvider>();
    _amountController = TextEditingController(
      text: expense?.amount.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: expense?.description ?? '',
    );
    _odometerController = TextEditingController(
      text: expense?.odometer.toString() ?? '',
    );
    _litersController = TextEditingController(
      text: expense?.liters != null && expense!.liters! > 0
          ? expense.liters.toString()
          : '',
    );
    _selectedCategory = expense?.category;
    _selectedVehicleId =
        expense?.vehicleId ??
        vehicleProvider.selectedVehicle?.id ??
        (vehicleProvider.vehicles.isNotEmpty
            ? vehicleProvider.vehicles.first.id
            : null);
    _isCashPayment = expense?.isCash ?? true;
    _selectedDate = expense?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _odometerController.dispose();
    _litersController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_hasCategory) return;
    if (!_formKey.currentState!.validate()) return;

    final expense = widget.expense;
    final effectiveVehicleId =
        _selectedVehicleId ??
        expense?.vehicleId ??
        context.read<VehicleProvider>().selectedVehicle?.id;
    if (effectiveVehicleId == null || effectiveVehicleId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Debes seleccionar un vehículo primero.'),
        ),
      );
      return;
    }

    final currentUserId = expense?.userId.isNotEmpty == true
        ? expense!.userId
        : widget.provider.userId;
    if (currentUserId == null || currentUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Error: Usuario no identificado. No se puede guardar.',
          ),
        ),
      );
      return;
    }

    final amount = double.parse(
      _amountController.text.trim().replaceAll(',', '.'),
    );

    ExpenseType mappedType;
    switch (_selectedCategory) {
      case 'Combustible':
        mappedType = ExpenseType.nafta;
        break;
      case 'Mantenimiento':
        mappedType = ExpenseType.mantenimiento;
        break;
      case 'Seguro':
        mappedType = ExpenseType.seguro;
        break;
      case 'Impuestos':
        mappedType = ExpenseType.impuestos;
        break;
      default:
        mappedType = ExpenseType.otros;
    }

    final liters = _showLiters
        ? (double.tryParse(
                _litersController.text.trim().replaceAll(',', '.'),
              ) ??
              0.0)
        : 0.0;
    final pricePerLiter = (liters > 0) ? (amount / liters) : 0.0;
    final odometer = _showOdometer
        ? int.parse(_odometerController.text.trim())
        : (expense?.odometer ?? 0);

    final newExpense = Expense(
      id: expense?.id ?? const Uuid().v4(),
      userId: currentUserId,
      vehicleId: effectiveVehicleId,
      amount: amount,
      odometer: odometer,
      category: _selectedCategory!,
      type: mappedType,
      date: _selectedDate,
      description: _descriptionController.text.trim(),
      liters: liters,
      pricePerLiter: pricePerLiter,
      isCash: _isCashPayment,
    );

    if (expense == null) {
      setState(() => _isSubmitting = true);
      try {
        await widget.provider.addExpense(newExpense);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.provider.errorMessage ??
                  'No fue posible guardar el gasto.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    } else {
      setState(() => _isSubmitting = true);
      try {
        await widget.provider.updateExpense(newExpense);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.provider.errorMessage ??
                  'No fue posible actualizar el gasto.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    }

    if (mounted) {
      final route = ModalRoute.of(context);
      if (route != null && route.isActive && route.isCurrent) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      ..._categories,
      if (_selectedCategory != null && _selectedCategory!.isNotEmpty)
        _selectedCategory!,
    }.toList();

    return AlertDialog(
      title: Text(widget.expense == null ? 'Añadir Gasto' : 'Editar Gasto'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Fecha: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                  style: const TextStyle(fontSize: 14),
                ),
                trailing: const Icon(Icons.calendar_today_rounded, size: 20),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedDate = picked;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              Consumer<VehicleProvider>(
                builder: (context, vehicleProvider, child) {
                  final validVehicles = vehicleProvider.vehicles
                      .where((v) => v.id != null && v.id!.isNotEmpty)
                      .toList();
                  if (validVehicles.length <= 1) {
                    return const SizedBox.shrink();
                  }
                  final currentVehicleId =
                      validVehicles.any((v) => v.id == _selectedVehicleId)
                      ? _selectedVehicleId
                      : validVehicles.first.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(currentVehicleId),
                      isExpanded: true,
                      initialValue: currentVehicleId,
                      decoration: const InputDecoration(labelText: 'Vehículo'),
                      items: validVehicles
                          .map(
                            (v) => DropdownMenuItem<String>(
                              value: v.id!,
                              child: Text(
                                '${v.brand} ${v.model}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedVehicleId = value;
                        });
                      },
                    ),
                  );
                },
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedCategory,
                hint: const Text(
                  'Categoría',
                  overflow: TextOverflow.ellipsis,
                ),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(c, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
                validator: (value) =>
                    value == null ? 'Selecciona una categoría' : null,
              ),
              if (_showLiters) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _litersController,
                  enabled: _hasCategory && !_isSubmitting,
                  decoration: InputDecoration(
                    labelText: _selectedCategory == 'Combustible'
                        ? 'Litros de Nafta'
                        : 'Litros (Opcional)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final raw = (value ?? '').trim();
                    if (_selectedCategory == 'Otros' && raw.isEmpty) {
                      return null;
                    }
                    final liters = double.tryParse(raw.replaceAll(',', '.'));
                    return liters == null || !liters.isFinite || liters <= 0
                        ? 'Ingresa litros válidos'
                        : null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                enabled: _hasCategory && !_isSubmitting,
                decoration: const InputDecoration(labelText: 'Monto (\$)'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (!_hasCategory) return null;
                  final amount = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );
                  return amount == null || !amount.isFinite || amount < 0
                      ? 'Monto inválido'
                      : null;
                },
              ),
              if (!_hasCategory || _showOdometer) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _odometerController,
                  enabled: _hasCategory && _showOdometer && !_isSubmitting,
                  decoration: const InputDecoration(labelText: 'Kilometraje'),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (!_hasCategory || !_showOdometer) return null;
                    final odometer = int.tryParse((value ?? '').trim());
                    return odometer == null || odometer < 0
                        ? 'Kilometraje inválido'
                        : null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                enabled: _hasCategory && !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Descripción (Opcional)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: (_hasCategory && !_isSubmitting) ? _submit : null,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}

class _ExpenseProviderErrorBanner extends StatelessWidget {
  const _ExpenseProviderErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        leading: Icon(
          Icons.error_outline,
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
        title: Text(
          message,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
        trailing: TextButton(
          onPressed: onRetry,
          child: const Text('Reintentar'),
        ),
      ),
    );
  }
}
