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
                    subtitle: Text('Patente: ${vehicle.plate}'),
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
                          onPressed: () async {
                            try {
                              await vehicleProvider.deleteVehicle(vehicle);
                            } catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error is ArgumentError
                                        ? 'No se puede eliminar el vehículo porque no tiene un ID válido.'
                                        : 'No fue posible eliminar el vehículo. Intenta nuevamente.',
                                  ),
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.error,
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _showVehicleDialog(
    BuildContext context,
    VehicleProvider provider, {
    Vehicle? vehicle,
  }) {
    final formKey = GlobalKey<FormState>();
    final brandController = TextEditingController(text: vehicle?.brand);
    final modelController = TextEditingController(text: vehicle?.model);
    final yearController = TextEditingController(
      text: vehicle?.year.toString(),
    );
    final plateController = TextEditingController(text: vehicle?.plate);
    final fuelEfficiencyController = TextEditingController(
      text: vehicle?.fuelEfficiency.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(vehicle == null ? 'Añadir Vehículo' : 'Editar Vehículo'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: brandController,
                  decoration: const InputDecoration(labelText: 'Marca'),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Campo requerido'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: modelController,
                  decoration: const InputDecoration(labelText: 'Modelo'),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Campo requerido'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: yearController,
                  decoration: const InputDecoration(labelText: 'Año'),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final year = int.tryParse(value ?? '');
                    return year == null || year < 1886 || year > 2100
                        ? 'Año inválido'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: plateController,
                  decoration: const InputDecoration(labelText: 'Patente'),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Campo requerido'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: fuelEfficiencyController,
                  decoration: const InputDecoration(
                    labelText: 'Rendimiento (km/L)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final efficiency = double.tryParse(value ?? '');
                    return efficiency == null ||
                            !efficiency.isFinite ||
                            efficiency <= 0 ||
                            efficiency > 1000
                        ? 'Rendimiento inválido'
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
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final currentUserId = provider.userId;
                if (currentUserId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Error: Usuario no identificado. No se puede guardar.',
                      ),
                    ),
                  );
                  return;
                }

                final newVehicle = Vehicle(
                  id: vehicle?.id ?? const Uuid().v4(),
                  userId: currentUserId,
                  brand: brandController.text,
                  model: modelController.text,
                  year: int.parse(yearController.text),
                  plate: plateController.text,
                  fuelEfficiency: double.parse(fuelEfficiencyController.text),
                  createdAt: vehicle?.createdAt ?? Timestamp.now(),
                );

                final Future<void> operation;
                if (vehicle == null) {
                  operation = provider.addVehicle(newVehicle);
                } else {
                  operation = provider.updateVehicle(newVehicle);
                }

                operation
                    .then((_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Vehículo guardado correctamente'),
                          ),
                        );
                        Navigator.of(context).pop();
                      }
                    })
                    .catchError((error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al guardar: $error'),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.error,
                          ),
                        );
                      }
                    });
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
