import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/providers/platform_provider.dart';
import 'package:myapp/providers/expense_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

enum IncomeDialogMode { start, editActive, complete, editCompleted }

class IncomesScreen extends StatelessWidget {
  const IncomesScreen({super.key});

  static Future<void> showIncomeDialog(
    BuildContext context,
    IncomeProvider provider, {
    Income? income,
    IncomeDialogMode? mode,
  }) {
    final resolvedMode =
        mode ??
        (income == null
            ? IncomeDialogMode.start
            : (income.isCompleted
                  ? IncomeDialogMode.editCompleted
                  : IncomeDialogMode.complete));

    return showDialog<void>(
      context: context,
      builder: (_) => _IncomeFormDialog(
        provider: provider,
        income: income,
        mode: resolvedMode,
      ),
    );
  }

  Future<void> _selectMonth(
    BuildContext context,
    IncomeProvider incomeProvider,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: incomeProvider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      helpText: 'Seleccionar Mes',
    );
    if (picked != null && context.mounted) {
      incomeProvider.updateFilter(picked);
      context.read<ExpenseProvider>().updateFilter(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final incomeProvider = context.watch<IncomeProvider>();
    final vehicleProvider = context.watch<VehicleProvider>();
    final filteredIncomes = incomeProvider.filteredIncomes
        .where((i) => vehicleProvider.matchesSelectedVehicle(i.vehicleId))
        .toList();
    final activeIncome = incomeProvider.activeIncome;
    final hasUnshownActive =
        activeIncome != null &&
        !filteredIncomes.any((i) => i.id == activeIncome.id);
    final incomes = hasUnshownActive
        ? <Income>[activeIncome, ...filteredIncomes]
        : filteredIncomes;

    final monthName = DateFormat(
      'MMMM yyyy',
      'es',
    ).format(incomeProvider.selectedDate);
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
            const Text('Ingresos y Jornadas'),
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
            onPressed: () => _selectMonth(context, incomeProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          if (incomeProvider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _ProviderErrorBanner(
                message: incomeProvider.errorMessage!,
                onRetry: () {
                  incomeProvider.clearError();
                  incomeProvider.fetchIncomes();
                },
              ),
            ),
          Expanded(
            child: incomeProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : incomes.isEmpty
                ? const Center(child: Text('No hay ingresos en este mes.'))
                : ListView.builder(
                    itemCount: incomes.length,
                    itemBuilder: (context, index) {
                      final income = incomes[index];
                      final isCompleted = income.isCompleted;
                      final isFromOtherMonth =
                          !isCompleted &&
                          hasUnshownActive &&
                          index == 0 &&
                          (income.date.year !=
                                  incomeProvider.selectedDate.year ||
                              income.date.month !=
                                  incomeProvider.selectedDate.month);
                      final colorScheme = Theme.of(context).colorScheme;
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? colorScheme.primaryContainer
                                  : colorScheme.secondaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.timer_rounded,
                              color: isCompleted
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSecondaryContainer,
                              size: 24,
                            ),
                          ),
                          title: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              income.platform,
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
                                '${income.date.day}/${income.date.month}/${income.date.year}',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (isCompleted) ...[
                                Text(
                                  'Bruto: \$${((income.subtotalEarning ?? 0) + (income.extraEarning ?? 0)).toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Neto: \$${income.totalEarning.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Kms: ${income.kilometersDriven}',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Nafta: \$${income.fuelCostForDay.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ] else ...[
                                Text(
                                  isFromOtherMonth
                                      ? 'En curso (iniciada en otro mes)'
                                      : 'En curso',
                                  style: TextStyle(
                                    color: colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Odómetro inicial: ${income.initialOdometer} km',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!isCompleted)
                                IconButton(
                                  tooltip: 'Editar jornada iniciada',
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    color: colorScheme.primary,
                                  ),
                                  onPressed: () => showIncomeDialog(
                                    context,
                                    incomeProvider,
                                    income: income,
                                    mode: IncomeDialogMode.editActive,
                                  ),
                                ),
                              PopupMenuButton<String>(
                                tooltip: 'Opciones de jornada',
                                icon: const Icon(Icons.more_vert),
                                onSelected: (value) {
                                  if (value == 'complete') {
                                    showIncomeDialog(
                                      context,
                                      incomeProvider,
                                      income: income,
                                      mode: IncomeDialogMode.complete,
                                    );
                                  } else if (value == 'edit_active') {
                                    showIncomeDialog(
                                      context,
                                      incomeProvider,
                                      income: income,
                                      mode: IncomeDialogMode.editActive,
                                    );
                                  } else if (value == 'edit') {
                                    showIncomeDialog(
                                      context,
                                      incomeProvider,
                                      income: income,
                                      mode: IncomeDialogMode.editCompleted,
                                    );
                                  } else if (value == 'delete') {
                                    _confirmDelete(
                                      context,
                                      incomeProvider,
                                      income,
                                    );
                                  }
                                },
                                itemBuilder: (context) => [
                                  if (!isCompleted) ...[
                                    PopupMenuItem(
                                      value: 'complete',
                                      child: ListTile(
                                        leading: Icon(
                                          Icons.flag_rounded,
                                          color: colorScheme.tertiary,
                                        ),
                                        title: const Text('Finalizar Jornada'),
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'edit_active',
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
                                  ],
                                  if (isCompleted)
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
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (incomeProvider.activeIncome != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'Ya tienes una jornada en curso. Finalízala antes de iniciar otra.',
                ),
                backgroundColor: Theme.of(context).colorScheme.tertiary,
              ),
            );
            return;
          }
          showIncomeDialog(
            context,
            incomeProvider,
            mode: IncomeDialogMode.start,
          );
        },
        tooltip: 'Agregar jornada',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    IncomeProvider provider,
    Income income,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: const Text(
          '¿Estás seguro de que deseas eliminar este ingreso? Esta acción no se puede deshacer.',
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
                await provider.deleteIncome(income);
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
                          'No fue posible eliminar el ingreso.',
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

class _IncomeFormDialog extends StatefulWidget {
  const _IncomeFormDialog({
    required this.provider,
    required this.mode,
    this.income,
  });

  final IncomeProvider provider;
  final Income? income;
  final IncomeDialogMode mode;

  @override
  State<_IncomeFormDialog> createState() => _IncomeFormDialogState();
}

class _IncomeFormDialogState extends State<_IncomeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _initialOdometerCtrl;
  late final TextEditingController _finalOdometerCtrl;
  late final TextEditingController _subtotalCtrl;
  late final TextEditingController _extraEarningCtrl;
  late DateTime _selectedDate;
  String? _selectedPlatform;
  String? _selectedVehicleId;
  bool _isSubmitting = false;

  bool get _isCompleting => widget.mode == IncomeDialogMode.complete;
  bool get _requiresCompletionFields =>
      widget.mode == IncomeDialogMode.complete ||
      widget.mode == IncomeDialogMode.editCompleted;
  bool get _canEditStartFields =>
      widget.mode == IncomeDialogMode.start ||
      widget.mode == IncomeDialogMode.editActive ||
      widget.mode == IncomeDialogMode.editCompleted;

  @override
  void initState() {
    super.initState();
    final income = widget.income;
    final vehicleProvider = context.read<VehicleProvider>();
    _initialOdometerCtrl = TextEditingController(
      text: income?.initialOdometer.toString() ?? '',
    );
    _finalOdometerCtrl = TextEditingController(
      text: _isCompleting ? '' : (income?.finalOdometer?.toString() ?? ''),
    );
    _subtotalCtrl = TextEditingController(
      text: _isCompleting ? '' : (income?.subtotalEarning?.toString() ?? ''),
    );
    _extraEarningCtrl = TextEditingController(
      text: income?.extraEarning != null && income!.extraEarning != 0
          ? income.extraEarning.toString()
          : (_isCompleting ? '' : (income?.extraEarning?.toString() ?? '')),
    );
    _selectedDate = income?.date ?? DateTime.now();
    _selectedPlatform = income?.platform;
    _selectedVehicleId =
        income?.vehicleId ??
        vehicleProvider.selectedVehicle?.id ??
        (vehicleProvider.vehicles.isNotEmpty
            ? vehicleProvider.vehicles.first.id
            : null);
  }

  @override
  void dispose() {
    _initialOdometerCtrl.dispose();
    _finalOdometerCtrl.dispose();
    _subtotalCtrl.dispose();
    _extraEarningCtrl.dispose();
    super.dispose();
  }

  String get _dialogTitle {
    switch (widget.mode) {
      case IncomeDialogMode.start:
        return 'Iniciar Jornada';
      case IncomeDialogMode.editActive:
        return 'Editar Jornada Iniciada';
      case IncomeDialogMode.complete:
        return 'Finalizar Jornada';
      case IncomeDialogMode.editCompleted:
        return 'Editar Jornada';
    }
  }

  String get _submitLabel {
    switch (widget.mode) {
      case IncomeDialogMode.start:
        return 'Iniciar';
      case IncomeDialogMode.editActive:
      case IncomeDialogMode.editCompleted:
        return 'Guardar';
      case IncomeDialogMode.complete:
        return 'Finalizar';
    }
  }

  Vehicle? _resolveVehicle(
    VehicleProvider vehicleProvider,
    String vehicleId,
  ) {
    for (final v in vehicleProvider.vehicles) {
      if (v.id == vehicleId) return v;
    }
    if (vehicleProvider.selectedVehicle?.id == vehicleId) {
      return vehicleProvider.selectedVehicle;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final vehicleProvider = context.read<VehicleProvider>();
    final expenseProvider = context.read<ExpenseProvider>();
    final income = widget.income;

    final effectiveVehicleId =
        _selectedVehicleId ??
        income?.vehicleId ??
        vehicleProvider.selectedVehicle?.id;
    if (effectiveVehicleId == null || effectiveVehicleId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Error: Debes registrar o seleccionar un vehículo primero.',
          ),
        ),
      );
      return;
    }

    final currentUserId = income?.userId.isNotEmpty == true
        ? income!.userId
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

    final initOdo = int.parse(_initialOdometerCtrl.text.trim());
    int? finalOdo;
    double? subtotal;
    double extra = 0.0;
    double fuel = 0.0;
    double total = 0.0;
    int kms = 0;
    bool completed = false;

    if (_requiresCompletionFields) {
      final odoText = _finalOdometerCtrl.text.trim();
      final subText = _subtotalCtrl.text.trim().replaceAll(',', '.');
      final extraText = _extraEarningCtrl.text.trim().replaceAll(',', '.');

      finalOdo = int.parse(odoText);
      subtotal = double.parse(subText);
      extra = extraText.isEmpty ? 0.0 : double.parse(extraText);
      kms = finalOdo - initOdo;

      final vehicleForIncome = _resolveVehicle(
        vehicleProvider,
        effectiveVehicleId,
      );
      if (vehicleForIncome != null && vehicleForIncome.fuelEfficiency > 0) {
        final latestFuel = expenseProvider.getLatestFuelExpense(
          effectiveVehicleId,
        );
        if (latestFuel != null &&
            latestFuel.pricePerLiter != null &&
            latestFuel.pricePerLiter! > 0) {
          final pricePerKm =
              latestFuel.pricePerLiter! / vehicleForIncome.fuelEfficiency;
          fuel = (kms > 0 ? kms : 0) * pricePerKm;
        }
      }

      total = (subtotal + extra) - fuel;
      completed = true;
    } else {
      completed = false;
    }

    final newIncome = Income(
      id: income?.id ?? const Uuid().v4(),
      userId: currentUserId,
      vehicleId: effectiveVehicleId,
      platform: (_selectedPlatform ?? income?.platform ?? '').trim(),
      date: _selectedDate,
      initialOdometer: initOdo,
      finalOdometer: finalOdo,
      subtotalEarning: subtotal,
      extraEarning: extra,
      fuelCostForDay: fuel,
      kilometersDriven: kms > 0 ? kms : 0,
      totalEarning: total,
      isCompleted: completed,
    );

    if (income == null) {
      setState(() => _isSubmitting = true);
      try {
        await widget.provider.addIncome(newIncome);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Jornada iniciada con éxito')),
          );
        }
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.provider.errorMessage ??
                  'No fue posible iniciar la jornada.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    } else {
      setState(() => _isSubmitting = true);
      try {
        await widget.provider.updateIncome(newIncome);
        if (mounted) {
          final message = _isCompleting
              ? 'Jornada finalizada y balance calculado'
              : 'Jornada actualizada';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: _isCompleting
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
          );
        }
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.provider.errorMessage ??
                  'No fue posible actualizar la jornada.',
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
    return AlertDialog(
      title: Text(_dialogTitle),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: ListView(
            shrinkWrap: true,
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
              if (_canEditStartFields) ...[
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
                        decoration: const InputDecoration(
                          labelText: 'Vehículo',
                        ),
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
                Consumer<PlatformProvider>(
                  builder: (context, platformProvider, child) {
                    final names = <String>{
                      ...platformProvider.platforms.map((p) => p.name),
                      if (_selectedPlatform != null &&
                          _selectedPlatform!.trim().isNotEmpty)
                        _selectedPlatform!,
                    }.toList();
                    final currentValue = names.contains(_selectedPlatform)
                        ? _selectedPlatform
                        : null;
                    return DropdownButtonFormField<String>(
                      key: ValueKey(currentValue),
                      isExpanded: true,
                      initialValue: currentValue,
                      hint: platformProvider.isLoading
                          ? const Text('Cargando plataformas...')
                          : const Text(
                              'Plataforma (Uber, Didi, etc.)',
                              overflow: TextOverflow.ellipsis,
                            ),
                      items: names
                          .map(
                            (name) => DropdownMenuItem(
                              value: name,
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedPlatform = value;
                        });
                      },
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Selecciona una plataforma'
                          : null,
                    );
                  },
                ),
              ] else if (widget.income != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Plataforma: ${widget.income!.platform}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _initialOdometerCtrl,
                decoration: const InputDecoration(
                  labelText: 'Odómetro Inicial (kms)',
                ),
                keyboardType: TextInputType.number,
                enabled: _canEditStartFields,
                validator: (value) {
                  final odometer = int.tryParse((value ?? '').trim());
                  return odometer == null || odometer < 0
                      ? 'Valor inválido'
                      : null;
                },
              ),
              if (_requiresCompletionFields) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _finalOdometerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Odómetro Final (kms)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final finalOdo = int.tryParse((value ?? '').trim());
                    final initOdo = int.tryParse(
                      _initialOdometerCtrl.text.trim(),
                    );
                    if (finalOdo == null) {
                      return 'Valor inválido';
                    }
                    if (initOdo != null && finalOdo <= initOdo) {
                      return 'Debe ser mayor al inicial';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _subtotalCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subtotal Recaudado',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el subtotal';
                    }
                    final parsed = double.tryParse(
                      value.trim().replaceAll(',', '.'),
                    );
                    if (parsed == null || !parsed.isFinite || parsed < 0) {
                      return 'Monto inválido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _extraEarningCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ingresos Extra / Propinas',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }
                    final parsed = double.tryParse(
                      value.trim().replaceAll(',', '.'),
                    );
                    if (parsed == null || !parsed.isFinite || parsed < 0) {
                      return 'Monto inválido';
                    }
                    return null;
                  },
                ),
              ],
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
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_submitLabel),
        ),
      ],
    );
  }
}

class _ProviderErrorBanner extends StatelessWidget {
  const _ProviderErrorBanner({required this.message, required this.onRetry});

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
