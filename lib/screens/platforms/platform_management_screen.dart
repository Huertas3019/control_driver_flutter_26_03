import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:myapp/models/platform_model.dart';
import 'package:myapp/providers/platform_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

class PlatformManagementScreen extends StatelessWidget {
  const PlatformManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final platformProvider = context.watch<PlatformProvider>();
    final platforms = platformProvider.platforms;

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
        title: const Text('Mis Plataformas'),
        actions: [
          IconButton(
            tooltip: 'Agregar plataforma',
            icon: const Icon(Icons.add),
            onPressed: () => _showPlatformDialog(context, platformProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          if (platformProvider.errorMessage != null)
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
                    platformProvider.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      platformProvider.clearError();
                      platformProvider.fetchPlatforms();
                    },
                    child: const Text('Reintentar'),
                  ),
                ),
              ),
            ),
          Expanded(
            child: platformProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : platforms.isEmpty
                ? const Center(
                    child: Text('No tienes plataformas registradas.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: platforms.length,
                    itemBuilder: (context, index) {
                      final platform = platforms[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(
                            platform.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Editar plataforma',
                                icon: Icon(
                                  Icons.edit,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                onPressed: () => _showPlatformDialog(
                                  context,
                                  platformProvider,
                                  platform: platform,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Eliminar plataforma',
                                icon: Icon(
                                  Icons.delete,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                onPressed: () => _confirmDeletePlatform(
                                  context,
                                  platformProvider,
                                  platform,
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
    );
  }

  void _confirmDeletePlatform(
    BuildContext context,
    PlatformProvider provider,
    Platform platform,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Deseas eliminar la plataforma "${platform.name}"?'),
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
                await provider.deletePlatform(platform.id ?? '');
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
                          'No fue posible eliminar la plataforma.',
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

  void _showPlatformDialog(
    BuildContext context,
    PlatformProvider provider, {
    Platform? platform,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) =>
          _PlatformFormDialog(provider: provider, platform: platform),
    );
  }
}

class _PlatformFormDialog extends StatefulWidget {
  const _PlatformFormDialog({required this.provider, this.platform});

  final PlatformProvider provider;
  final Platform? platform;

  @override
  State<_PlatformFormDialog> createState() => _PlatformFormDialogState();
}

class _PlatformFormDialogState extends State<_PlatformFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.platform?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final platform = widget.platform;
    final currentUserId = platform?.userId.isNotEmpty == true
        ? platform!.userId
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

    final newPlatform = Platform(
      id: platform?.id ?? const Uuid().v4(),
      userId: currentUserId,
      name: _nameController.text.trim(),
    );

    try {
      if (platform == null) {
        await widget.provider.addPlatform(newPlatform);
      } else {
        await widget.provider.updatePlatform(newPlatform);
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.provider.errorMessage ??
                'No fue posible guardar la plataforma.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.platform == null ? 'Añadir Plataforma' : 'Editar Plataforma',
      ),
      content: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nombre de la Plataforma',
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Campo requerido'
                : null,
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
