import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../providers/expense_provider.dart';
import '../../providers/income_provider.dart';
import '../home/reports_widgets.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  Future<void> _selectMonth(
    BuildContext context,
    IncomeProvider incomeProvider,
    ExpenseProvider expenseProvider,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: incomeProvider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      helpText: 'Seleccionar mes',
    );
    if (picked != null) {
      incomeProvider.updateFilter(picked);
      expenseProvider.updateFilter(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final incomeProvider = context.watch<IncomeProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Informes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Seleccionar mes',
            onPressed: () =>
                _selectMonth(context, incomeProvider, expenseProvider),
          ),
        ],
      ),
      body: incomeProvider.isLoading || expenseProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        DateFormat(
                          'MMMM yyyy',
                          'es',
                        ).format(incomeProvider.selectedDate),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 16),
                      ReportsWidgets.buildReports(
                        context,
                        expenseProvider,
                        incomeProvider,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
