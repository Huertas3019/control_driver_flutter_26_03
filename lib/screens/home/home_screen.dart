import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:myapp/providers/maintenance_provider.dart';
import 'package:myapp/screens/home/reports_widgets.dart';
import 'package:myapp/services/analytics_engine.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Vehicle? selectedVehicle;

  @override
  void initState() {
    super.initState();
    // Data is now fetched in the providers' constructors.
    // No need to call fetch methods here initially.
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().user;
    final vehicleProvider = context.watch<VehicleProvider>();
    final incomeProvider = context.watch<IncomeProvider>();

    if (selectedVehicle == null && vehicleProvider.vehicles.isNotEmpty) {
      selectedVehicle = vehicleProvider.vehicles.first;
    }

    final expenseProvider = context.watch<ExpenseProvider>();
    final maintenanceProvider = context.watch<MaintenanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Panel de Control')),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWideLayout = constraints.maxWidth >= 900;
            final horizontalPadding = constraints.maxWidth >= 1200
                ? AppSpacing.xl
                : AppSpacing.md;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: AppSpacing.lg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildGreeting(user?.displayName, user?.email),
                      const SizedBox(height: AppSpacing.lg),
                      if (isWideLayout)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildVehicleSelector(vehicleProvider),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildFinancialOverview(),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildMaintenanceAlerts(
                                    context,
                                    vehicleProvider,
                                    incomeProvider,
                                    expenseProvider,
                                    maintenanceProvider,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildActiveWorkdayCard(incomeProvider),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildFuelPrompt(
                                    context,
                                    vehicleProvider,
                                    expenseProvider,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildAdvancedReportsCard(context),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildMaintenanceAlerts(
                          context,
                          vehicleProvider,
                          incomeProvider,
                          expenseProvider,
                          maintenanceProvider,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildActiveWorkdayCard(incomeProvider),
                        const SizedBox(height: AppSpacing.md),
                        _buildVehicleSelector(vehicleProvider),
                        const SizedBox(height: AppSpacing.md),
                        _buildFuelPrompt(
                          context,
                          vehicleProvider,
                          expenseProvider,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _buildFinancialOverview(),
                        const SizedBox(height: AppSpacing.lg),
                        _buildAdvancedReportsCard(context),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      ReportsWidgets.buildReports(
                        context,
                        expenseProvider,
                        incomeProvider,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGreeting(String? displayName, String? email) {
    final name = displayName?.trim().isNotEmpty == true
        ? displayName!.trim().split(RegExp(r'\s+')).first
        : email?.split('@').first.trim();
    final greetingName = name?.isNotEmpty == true ? name! : 'conductor';

    final theme = Theme.of(context);

    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.waving_hand_rounded,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $greetingName',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Este es el resumen de tu actividad.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _refreshData() async {
    // We call the fetch methods directly. They will notify their listeners.
    context.read<VehicleProvider>().fetchVehicles();
    context.read<ExpenseProvider>().fetchExpenses();
    context.read<IncomeProvider>().fetchIncomes();

    // Add a small delay for a better user experience with the refresh indicator.
    await Future.delayed(const Duration(seconds: 1));
  }

  Widget _buildVehicleSelector(VehicleProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.vehicles.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Icon(
                Icons.directions_car_rounded,
                size: 64,
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                '¡Bienvenido! Comienza registrando tu primer vehículo para llevar el control.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Agregar Vehículo'),
                onPressed: () => context.push('/vehicles'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: DropdownButtonFormField<Vehicle>(
        key: ValueKey(selectedVehicle),
        isExpanded: true,
        initialValue: selectedVehicle,
        onChanged: (Vehicle? newValue) {
          setState(() {
            selectedVehicle = newValue;
            provider.setSelectedVehicleId(newValue?.id ?? '');
          });
        },
        items: provider.vehicles.map<DropdownMenuItem<Vehicle>>((
          Vehicle vehicle,
        ) {
          return DropdownMenuItem<Vehicle>(
            value: vehicle,
            child: Text(
              '${vehicle.brand} ${vehicle.model}',
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        decoration: InputDecoration(
          labelText: 'Vehículo Seleccionado',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          prefixIcon: Icon(
            Icons.local_taxi_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildFuelPrompt(
    BuildContext context,
    VehicleProvider vehicleProvider,
    ExpenseProvider expenseProvider,
  ) {
    if (selectedVehicle == null || vehicleProvider.vehicles.isEmpty) {
      return const SizedBox.shrink();
    }

    final latestFuel = expenseProvider.getLatestFuelExpense(
      selectedVehicle!.id!,
    );
    if (latestFuel != null) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.secondaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.local_gas_station_rounded,
          color: colorScheme.onSecondaryContainer,
        ),
        title: Text(
          'Falta gasto de combustible',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSecondaryContainer,
          ),
        ),
        subtitle: Text(
          'Añade un gasto para calcular el rendimiento.',
          style: TextStyle(color: colorScheme.onSecondaryContainer),
        ),
        trailing: FilledButton.tonal(
          onPressed: () => context.push('/expenses'),
          child: const Text('Añadir'),
        ),
      ),
    );
  }

  Widget _buildActiveWorkdayCard(IncomeProvider provider) {
    if (provider.isLoading) return const SizedBox.shrink();

    final activeIncomes = provider.incomes.where((i) => !i.isCompleted);
    if (activeIncomes.isEmpty) return const SizedBox.shrink();

    final activeIncome = activeIncomes.first;

    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.play_arrow_rounded,
                  color: colorScheme.onPrimaryContainer,
                  size: 28,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Jornada Activa',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Plataforma: ${activeIncome.platform}',
              style: TextStyle(
                fontSize: 16,
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Km Inicial: ${activeIncome.initialOdometer} km',
              style: TextStyle(
                fontSize: 15,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.push('/incomes'),
                child: const Text('Ir a finalizar jornada'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialOverview() {
    return Consumer2<ExpenseProvider, IncomeProvider>(
      builder: (context, expenseProvider, incomeProvider, child) {
        final filteredIncomes = incomeProvider.filteredIncomes;
        final filteredExpenses = expenseProvider.filteredExpenses;
        final totalIncome = AnalyticsEngine.completedGrossIncome(
          filteredIncomes,
        );
        final totalExpenses = AnalyticsEngine.totalExpenses(filteredExpenses);
        final netProfit = AnalyticsEngine.netEarnings(
          filteredIncomes,
          filteredExpenses,
        );

        final monthName = DateFormat(
          'MMMM yyyy',
          'es',
        ).format(incomeProvider.selectedDate);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Resumen de $monthName',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_month),
                  onPressed: () =>
                      _selectMonth(context, incomeProvider, expenseProvider),
                  tooltip: 'Cambiar Mes',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final incomeCard = _buildValueCard(
                  'Ingresos Brutos',
                  totalIncome,
                  Theme.of(context).colorScheme.primary,
                  Icons.arrow_upward,
                );
                final expenseCard = _buildValueCard(
                  'Gastos Reales',
                  totalExpenses,
                  Theme.of(context).colorScheme.error,
                  Icons.arrow_downward,
                );

                if (constraints.maxWidth < 370) {
                  return Column(
                    children: [
                      incomeCard,
                      const SizedBox(height: AppSpacing.sm),
                      expenseCard,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: incomeCard),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: expenseCard),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildBalanceCard(netProfit),
          ],
        );
      },
    );
  }

  int _getCurrentOdometer(
    IncomeProvider ip,
    ExpenseProvider ep,
    String vehicleId,
  ) {
    int maxIn = ip.incomes
        .where((i) => i.vehicleId == vehicleId && i.finalOdometer != null)
        .fold(0, (max, i) => i.finalOdometer! > max ? i.finalOdometer! : max);

    // Also check initialOdometer as it might be higher if a workday is active
    int maxInInit = ip.incomes
        .where((i) => i.vehicleId == vehicleId)
        .fold(0, (max, i) => i.initialOdometer > max ? i.initialOdometer : max);

    int maxEx = ep.expenses
        .where((e) => e.vehicleId == vehicleId)
        .fold(0, (max, e) => e.odometer > max ? e.odometer : max);

    int maxAll = maxIn > maxEx ? maxIn : maxEx;
    return maxAll > maxInInit ? maxAll : maxInInit;
  }

  Widget _buildMaintenanceAlerts(
    BuildContext context,
    VehicleProvider vp,
    IncomeProvider ip,
    ExpenseProvider ep,
    MaintenanceProvider mp,
  ) {
    if (selectedVehicle == null || vp.vehicles.isEmpty) {
      return const SizedBox.shrink();
    }

    final currentOdometer = _getCurrentOdometer(ip, ep, selectedVehicle!.id!);
    if (currentOdometer == 0) return const SizedBox.shrink(); // No data yet

    final vehicleMaintenances = mp.maintenances
        .where((m) => m.vehicleId == selectedVehicle!.id!)
        .toList();
    if (vehicleMaintenances.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    List<Widget> alertCards = [];

    for (var m in vehicleMaintenances) {
      final nextDue = m.nextDueKm;
      final diff = nextDue - currentOdometer;

      if (diff <= 100) {
        final isOverdue = diff < 0;
        alertCards.add(
          Card(
            color: isOverdue
                ? colorScheme.errorContainer
                : colorScheme.secondaryContainer,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                Icons.warning_amber_rounded,
                color: isOverdue
                    ? colorScheme.onErrorContainer
                    : colorScheme.onSecondaryContainer,
                size: 32,
              ),
              title: Text(
                '${m.description} ${isOverdue ? 'Vencido' : 'Próximo'}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isOverdue
                      ? colorScheme.onErrorContainer
                      : colorScheme.onSecondaryContainer,
                ),
              ),
              subtitle: Text(
                isOverdue
                    ? 'Te pasaste por ${diff.abs()} km (Toca a los $nextDue km)'
                    : 'Faltan $diff km (Toca a los $nextDue km)',
                style: TextStyle(
                  color: isOverdue
                      ? colorScheme.onErrorContainer
                      : colorScheme.onSecondaryContainer,
                ),
              ),
              trailing: FilledButton.tonal(
                onPressed: () => context.push('/maintenance'),
                child: const Text('Ver'),
              ),
            ),
          ),
        );
      }
    }

    if (alertCards.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Alertas de Mantenimiento',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...alertCards,
      ],
    );
  }

  Widget _buildValueCard(
    String title,
    double amount,
    Color accentColor,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 18),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '\$${amount.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(double netProfit) {
    final isPositive = netProfit >= 0;
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = isPositive
        ? colorScheme.primaryContainer
        : colorScheme.errorContainer;
    final foregroundColor = isPositive
        ? colorScheme.onPrimaryContainer
        : colorScheme.onErrorContainer;

    return Card(
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Neto de jornadas',
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '\$${netProfit.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: foregroundColor,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isPositive
                  ? Icons.account_balance_wallet_outlined
                  : Icons.money_off,
              color: foregroundColor,
              size: 30,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectMonth(
    BuildContext context,
    IncomeProvider incomeProvider,
    ExpenseProvider expenseProvider,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: incomeProvider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      helpText: 'Seleccionar Mes',
    );
    if (picked != null) {
      incomeProvider.updateFilter(picked);
      expenseProvider.updateFilter(picked);
    }
  }

  Widget _buildAdvancedReportsCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: () => context.push('/advanced-reports'),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.secondaryContainer,
                foregroundColor: theme.colorScheme.onSecondaryContainer,
                child: const Icon(Icons.insights),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Análisis avanzado',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Explora tus mejores días, semanas y meses.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
