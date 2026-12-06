import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:myapp/providers/maintenance_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/models/maintenance_model.dart';
import 'package:uuid/uuid.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  @override
  Widget build(BuildContext context) {
    final maintenanceProvider = context.watch<MaintenanceProvider>();
    final vehicleProvider = context.watch<VehicleProvider>();

    final selectedVehicleId = vehicleProvider.selectedVehicle?.id;
    final hasVehicles = vehicleProvider.vehicles.isNotEmpty;

    if (!hasVehicles && selectedVehicleId == null) {
      return Scaffold(
        appBar: AppBar(
          leading: _buildBackButton(context),
          title: const Text('Mantenimiento'),
        ),
        body: const Center(
          child: Text('Registra un vehículo primero.'),
        ),
      );
    }

    final maintenances = maintenanceProvider.maintenances
        .where((m) => vehicleProvider.matchesSelectedVehicle(m.vehicleId))
        .toList();
    final defaultVehicleId =
        selectedVehicleId ??
        vehicleProvider.vehicles.first.id ??
        '';
    final showVehicleInCard =
        vehicleProvider.isAllVehiclesSelected &&
        vehicleProvider.vehicles.length > 1;

    return Scaffold(
      appBar: AppBar(
        leading: _buildBackButton(context),
        title: const Text('Mantenimiento'),
      ),
      body: Column(
        children: [
          if (maintenanceProvider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Material(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  leading: Icon(
                    Icons.error_outline,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                  title: Text(
                    maintenanceProvider.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      maintenanceProvider.clearError();
                      maintenanceProvider.fetchMaintenances();
                    },
                    child: const Text('Reintentar'),
                  ),
                ),
              ),
            ),
          Expanded(
            child: maintenanceProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : maintenances.isEmpty
                ? const Center(
                    child: Text('No hay mantenimientos registrados.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: maintenances.length,
                    itemBuilder: (context, index) {
                      final maintenance = maintenances[index];
                      final colorScheme = Theme.of(context).colorScheme;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            child: const Icon(Icons.build),
                          ),
                          title: Text(
                            maintenance.description,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              if (showVehicleInCard)
                                Text(
                                  'Vehículo: ${vehicleProvider.vehicleLabel(maintenance.vehicleId)}',
                                ),
                              Text(
                                'Último: ${maintenance.lastMaintenanceKm} km | Próximo: ${maintenance.nextDueKm} km',
                              ),
                              Text('Intervalo: ${maintenance.intervalKm} km'),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Opciones de mantenimiento',
                            onSelected: (value) {
                              if (value == 'edit') {
                                _showMaintenanceDialog(
                                  context,
                                  maintenance.vehicleId,
                                  maintenanceProvider,
                                  maintenance: maintenance,
                                );
                              } else if (value == 'complete') {
                                _markCompleted(
                                  context,
                                  maintenance,
                                  maintenanceProvider,
                                );
                              } else if (value == 'delete') {
                                _confirmDelete(
                                  context,
                                  maintenance,
                                  maintenanceProvider,
                                );
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: ListTile(
                                  leading: Icon(Icons.edit_rounded),
                                  title: Text('Editar'),
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                              PopupMenuItem(
                                value: 'complete',
                                child: ListTile(
                                  leading: Icon(Icons.check_circle_outline),
                                  title: Text('Marcar completado'),
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: ListTile(
                                  leading: Icon(Icons.delete_outline_rounded),
                                  title: Text('Eliminar'),
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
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
        tooltip: 'Agregar mantenimiento',
        onPressed: defaultVehicleId.isEmpty
            ? null
            : () => _showMaintenanceDialog(
                context,
                defaultVehicleId,
                maintenanceProvider,
              ),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return IconButton(
      tooltip: 'Volver',
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      },
    );
  }

  void _confirmDelete(
    BuildContext context,
    Maintenance m,
    MaintenanceProvider mp,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Deseas eliminar "${m.description}"?'),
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
                await mp.deleteMaintenance(m.id);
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
                      mp.errorMessage ??
                          'No fue posible eliminar el mantenimiento.',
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

  Future<void> _markCompleted(
    BuildContext context,
    Maintenance m,
    MaintenanceProvider mp,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _CompleteMaintenanceDialog(maintenance: m, provider: mp),
    );
  }

  Future<void> _showMaintenanceDialog(
    BuildContext context,
    String vehicleId,
    MaintenanceProvider mp, {
    Maintenance? maintenance,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _MaintenanceFormDialog(
        vehicleId: vehicleId,
        provider: mp,
        maintenance: maintenance,
      ),
    );
  }
}

class _CompleteMaintenanceDialog extends StatefulWidget {
  const _CompleteMaintenanceDialog({
    required this.maintenance,
    required this.provider,
  });

  final Maintenance maintenance;
  final MaintenanceProvider provider;

  @override
  State<_CompleteMaintenanceDialog> createState() =>
      _CompleteMaintenanceDialogState();
}

class _CompleteMaintenanceDialogState
    extends State<_CompleteMaintenanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _kmController;

  @override
  void initState() {
    super.initState();
    _kmController = TextEditingController(
      text: widget.maintenance.nextDueKm.toString(),
    );
  }

  @override
  void dispose() {
    _kmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final newKm = int.parse(_kmController.text.trim());
    final m = widget.maintenance;
    final updatedM = Maintenance(
      id: m.id,
      userId: m.userId,
      vehicleId: m.vehicleId,
      description: m.description,
      lastMaintenanceKm: newKm,
      intervalKm: m.intervalKm,
    );
    try {
      await widget.provider.updateMaintenance(updatedM);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.provider.errorMessage ??
                'No fue posible actualizar el mantenimiento.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Marcar Completado'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '¿A qué kilometraje realizaste el ${widget.maintenance.description}?',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _kmController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kilómetros',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final km = int.tryParse((value ?? '').trim());
                return km == null || km < 0 ? 'Kilometraje inválido' : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _MaintenanceFormDialog extends StatefulWidget {
  const _MaintenanceFormDialog({
    required this.vehicleId,
    required this.provider,
    this.maintenance,
  });

  final String vehicleId;
  final MaintenanceProvider provider;
  final Maintenance? maintenance;

  @override
  State<_MaintenanceFormDialog> createState() => _MaintenanceFormDialogState();
}

class _MaintenanceFormDialogState extends State<_MaintenanceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descController;
  late final TextEditingController _lastKmController;
  late final TextEditingController _intervalController;

  @override
  void initState() {
    super.initState();
    final m = widget.maintenance;
    _descController = TextEditingController(text: m?.description ?? '');
    _lastKmController = TextEditingController(
      text: m?.lastMaintenanceKm.toString() ?? '',
    );
    _intervalController = TextEditingController(
      text: m?.intervalKm.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _descController.dispose();
    _lastKmController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final existing = widget.maintenance;
    final currentUserId = existing?.userId.isNotEmpty == true
        ? existing!.userId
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

    final item = Maintenance(
      id: existing?.id ?? const Uuid().v4(),
      userId: currentUserId,
      vehicleId: existing?.vehicleId ?? widget.vehicleId,
      description: _descController.text.trim(),
      lastMaintenanceKm: int.parse(_lastKmController.text.trim()),
      intervalKm: int.parse(_intervalController.text.trim()),
    );

    try {
      if (existing == null) {
        await widget.provider.addMaintenance(item);
      } else {
        await widget.provider.updateMaintenance(item);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.provider.errorMessage ??
                'No fue posible guardar el mantenimiento.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.maintenance != null;
    return AlertDialog(
      title: Text(isEditing ? 'Editar Mantenimiento' : 'Nuevo Mantenimiento'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Descripción (Ej. Aceite)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Requerido'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _intervalController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Intervalo en km (Ej. 3000)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final interval = int.tryParse((value ?? '').trim());
                  return interval == null || interval <= 0
                      ? 'Intervalo inválido'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lastKmController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Último cambio (km)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final kilometers = int.tryParse((value ?? '').trim());
                  return kilometers == null || kilometers < 0
                      ? 'Kilometraje inválido'
                      : null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Actualizar' : 'Guardar'),
        ),
      ],
    );
  }
}
