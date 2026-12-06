import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:uuid/uuid.dart';

class VehicleManagementScreen extends StatelessWidget {
  const VehicleManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vehicleProvider = context.watch<VehicleProvider>();
    final vehicles = vehicleProvider.vehicles;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
        ),
        title: const Text('Mis Vehículos'),
        actions: [
          IconButton(
            tooltip: 'Agregar vehículo',
            icon: const Icon(Icons.add),
            onPressed: () => _showVehicleDialog(context, vehicleProvider),
          ),
        ],
      ),
      body: vehicleProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vehicles.isEmpty
          ? const Center(child: Text('No tienes vehículos registrados.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: vehicles.length,
              itemBuilder: (context, index) {
                final vehicle = vehicles[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(
                      '${vehicle.brand} ${vehicle.model}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Patente: ${vehicle.plate} · ${vehicle.fuelEfficiency} km/L',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar vehículo',
                          icon: Icon(
                            Icons.edit,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          onPressed: () => _showVehicleDialog(
                            context,
                            vehicleProvider,
                            vehicle: vehicle,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar vehículo',
                          icon: Icon(
                            Icons.delete,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          onPressed: () => _confirmDeleteVehicle(
                            context,
                            vehicleProvider,
                            vehicle,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _confirmDeleteVehicle(
    BuildContext context,
    VehicleProvider vehicleProvider,
    Vehicle vehicle,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text(
          '¿Deseas eliminar el vehículo ${vehicle.brand} ${vehicle.model} (${vehicle.plate})?',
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
                await vehicleProvider.deleteVehicle(vehicle);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              } catch (error) {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      error is ArgumentError
                          ? 'No se puede eliminar el vehículo porque no tiene un ID válido.'
                          : 'No fue posible eliminar el vehículo. Intenta nuevamente.',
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

  void _showVehicleDialog(
    BuildContext context,
    VehicleProvider provider, {
    Vehicle? vehicle,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => _VehicleFormDialog(provider: provider, vehicle: vehicle),
    );
  }
}

class _VehicleFormDialog extends StatefulWidget {
  const _VehicleFormDialog({required this.provider, this.vehicle});

  final VehicleProvider provider;
  final Vehicle? vehicle;

  @override
  State<_VehicleFormDialog> createState() => _VehicleFormDialogState();
}

class _VehicleFormDialogState extends State<_VehicleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _yearController;
  late final TextEditingController _plateController;
  late final TextEditingController _fuelEfficiencyController;
  late final TextEditingController _nicknameController;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _brandController = TextEditingController(text: vehicle?.brand ?? '');
    _modelController = TextEditingController(text: vehicle?.model ?? '');
    _yearController = TextEditingController(
      text: vehicle?.year.toString() ?? '',
    );
    _plateController = TextEditingController(text: vehicle?.plate ?? '');
    _fuelEfficiencyController = TextEditingController(
      text: vehicle?.fuelEfficiency.toString() ?? '',
    );
    _nicknameController = TextEditingController(text: vehicle?.nickname ?? '');
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _plateController.dispose();
    _fuelEfficiencyController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final vehicle = widget.vehicle;
    final currentUserId = vehicle?.userId.isNotEmpty == true
        ? vehicle!.userId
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

    final nicknameText = _nicknameController.text.trim();
    final newVehicle = Vehicle(
      id: vehicle?.id ?? const Uuid().v4(),
      userId: currentUserId,
      brand: _brandController.text.trim(),
      model: _modelController.text.trim(),
      year: int.parse(_yearController.text.trim()),
      plate: _plateController.text.trim(),
      fuelEfficiency: double.parse(
        _fuelEfficiencyController.text.trim().replaceAll(',', '.'),
      ),
      nickname: nicknameText.isEmpty ? null : nicknameText,
      createdAt: vehicle?.createdAt ?? Timestamp.now(),
    );

    try {
      if (vehicle == null) {
        await widget.provider.addVehicle(newVehicle);
      } else {
        await widget.provider.updateVehicle(newVehicle);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vehículo guardado correctamente')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar: $error'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.vehicle == null ? 'Añadir Vehículo' : 'Editar Vehículo',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _brandController,
                decoration: const InputDecoration(labelText: 'Marca'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Campo requerido'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _modelController,
                decoration: const InputDecoration(labelText: 'Modelo'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Campo requerido'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _yearController,
                decoration: const InputDecoration(labelText: 'Año'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final year = int.tryParse((value ?? '').trim());
                  return year == null || year < 1886 || year > 2100
                      ? 'Año inválido'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _plateController,
                decoration: const InputDecoration(labelText: 'Patente'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Campo requerido'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _fuelEfficiencyController,
                decoration: const InputDecoration(
                  labelText: 'Rendimiento (km/L)',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final efficiency = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );
                  return efficiency == null ||
                          !efficiency.isFinite ||
                          efficiency <= 0 ||
                          efficiency > 1000
                      ? 'Rendimiento inválido'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nicknameController,
                decoration: const InputDecoration(
                  labelText: 'Apodo (Opcional)',
                ),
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
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
