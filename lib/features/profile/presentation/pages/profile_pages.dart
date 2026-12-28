import 'package:ecommerce_app/core/di/injection.dart';
import 'package:ecommerce_app/core/offline/locale_cubit.dart';
import 'package:ecommerce_app/core/theme/theme_cubit.dart';
import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ecommerce_app/features/cart/domain/entities/cart_models.dart';
import 'package:ecommerce_app/features/cart/domain/repositories/commerce_repositories.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final theme = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profile)),
      body: ListView(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(user?.displayName ?? ''),
            subtitle: Text(user?.email ?? ''),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => context.push('/profile/edit'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: Text(l10n.wishlist),
            onTap: () => context.push('/wishlist'),
          ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(l10n.savedAddresses),
            onTap: () => context.push('/profile/addresses'),
          ),
          const Divider(),
          ListTile(title: Text(l10n.appearance)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(value: ThemeMode.system, label: Text(l10n.systemTheme)),
                ButtonSegment(value: ThemeMode.light, label: Text(l10n.lightTheme)),
                ButtonSegment(value: ThemeMode.dark, label: Text(l10n.darkTheme)),
              ],
              selected: {theme},
              onSelectionChanged: (value) => context.read<ThemeCubit>().setMode(value.first),
            ),
          ),
          ListTile(title: Text(l10n.language)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'es', label: Text('Español')),
              ],
              selected: {locale},
              onSelectionChanged: (value) => context.read<LocaleCubit>().setLocale(value.first),
            ),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(l10n.signOut),
            onTap: () => context.read<AuthBloc>().add(const AuthSignOutRequested()),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
            title: Text(l10n.deleteAccount),
            onTap: () async {
              await getIt<AuthRepository>().deleteAccount();
              if (context.mounted) {
                context.read<AuthBloc>().add(const AuthSignOutRequested());
              }
            },
          ),
        ],
      ),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: context.read<AuthBloc>().state.user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editProfile)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.fullName),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: l10n.save,
              onPressed: () async {
                await getIt<AuthRepository>().updateDisplayName(_name.text);
                if (context.mounted) context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AddressesPage extends StatelessWidget {
  const AddressesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.savedAddresses)),
      body: FutureBuilder<List<Address>>(
        future: getIt<AddressRepository>().load(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }
          if (items.isEmpty) {
            return EmptyView(message: l10n.emptyAddresses, icon: Icons.location_off_outlined);
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final address = items[index];
              return ListTile(
                title: Text(address.fullName),
                subtitle: Text(address.summary),
              );
            },
          );
        },
      ),
    );
  }
}
