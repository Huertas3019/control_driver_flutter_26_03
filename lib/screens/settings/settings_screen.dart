import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../providers/theme_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../providers/platform_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final user = authService.user;
    final vehicleProvider = context.watch<VehicleProvider>();
    final platformProvider = context.watch<PlatformProvider>();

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
        title: const Text('Ajustes'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _buildProfileCard(
                context,
                user: user,
                vehicleProvider: vehicleProvider,
                platformProvider: platformProvider,
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Vehículos'),
                      leading: const Icon(Icons.directions_car_outlined),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/vehicles'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Plataformas'),
                      leading: const Icon(Icons.workspaces_outline),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/platforms'),
                    ),
                    const Divider(height: 1),
                    Builder(
                      builder: (context) {
                        final isDarkActive =
                            themeProvider.themeMode == ThemeMode.dark ||
                            (themeProvider.themeMode == ThemeMode.system &&
                                Theme.of(context).brightness ==
                                    Brightness.dark);
                        return SwitchListTile(
                          title: const Text('Modo Oscuro'),
                          value: isDarkActive,
                          onChanged: (value) {
                            themeProvider.setDarkMode(value);
                          },
                          secondary: Icon(
                            isDarkActive
                                ? Icons.dark_mode_outlined
                                : Icons.light_mode_outlined,
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Cerrar Sesión'),
                      leading: Icon(
                        Icons.logout,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      onTap: () async {
                        await authService.signOut();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(
    BuildContext context, {
    required User? user,
    required VehicleProvider vehicleProvider,
    required PlatformProvider platformProvider,
  }) {
    final displayName = user?.displayName?.trim();
    final email = user?.email?.trim();
    final title = displayName?.isNotEmpty == true
        ? displayName!
        : (email?.isNotEmpty == true ? email! : 'Mi perfil');
    final avatarLetter = title == 'Mi perfil' ? '?' : title[0].toUpperCase();
    final createdAt = user?.metadata.creationTime;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primaryContainer,
                  child: Text(
                    avatarLetter,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (email?.isNotEmpty == true)
              _profileDetail(
                context,
                icon: Icons.email_outlined,
                label: 'Correo electrónico',
                value: email!,
              ),
            if (user?.phoneNumber?.isNotEmpty == true)
              _profileDetail(
                context,
                icon: Icons.phone_outlined,
                label: 'Teléfono',
                value: user!.phoneNumber!,
              ),
            if (createdAt != null)
              _profileDetail(
                context,
                icon: Icons.calendar_today_outlined,
                label: 'Cuenta creada',
                value: '${createdAt.day}/${createdAt.month}/${createdAt.year}',
              ),
            _profileDetail(
              context,
              icon: Icons.verified_user_outlined,
              label: 'Correo verificado',
              value: user?.emailVerified == true ? 'Sí' : 'Pendiente',
            ),
            const Divider(height: 24),
            Text(
              'Vehículos registrados (${vehicleProvider.vehicles.length})',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (vehicleProvider.isLoading && vehicleProvider.vehicles.isEmpty)
              const LinearProgressIndicator()
            else if (vehicleProvider.vehicles.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Aún no registraste vehículos.'),
              )
            else
              ...vehicleProvider.vehicles.map(
                (vehicle) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.directions_car_outlined),
                  title: Text(
                    '${vehicle.nickname?.trim().isNotEmpty == true ? '${vehicle.nickname!.trim()} · ' : ''}${vehicle.brand} ${vehicle.model}',
                  ),
                  subtitle: Text('${vehicle.year} · ${vehicle.plate}'),
                ),
              ),
            const Divider(height: 24),
            Text(
              'Plataformas registradas (${platformProvider.platforms.length})',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (platformProvider.isLoading &&
                platformProvider.platforms.isEmpty)
              const LinearProgressIndicator()
            else if (platformProvider.platforms.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Aún no registraste plataformas.'),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: platformProvider.platforms
                      .map((platform) => Chip(label: Text(platform.name)))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _profileDetail(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, softWrap: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
