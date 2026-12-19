import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'homepage.dart';
import 'models/store_profile.dart';
import 'services/user_profile_service.dart';
import 'widgets/store_ui.dart';

class AppRoleGate extends StatefulWidget {
  const AppRoleGate({super.key});

  @override
  State<AppRoleGate> createState() => _AppRoleGateState();
}

class _AppRoleGateState extends State<AppRoleGate> {
  late Future<StoreProfile?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = UserProfileService.instance.fetchCurrentProfile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StoreProfile?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: StoreLoadingView(label: 'Loading store profile…'),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: StoreEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could Not Load Profile',
              subtitle: '${snapshot.error}',
              action: Wrap(
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _profileFuture = UserProfileService.instance
                          .fetchCurrentProfile();
                    }),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                  FilledButton.icon(
                    onPressed: () => Supabase.instance.client.auth.signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          );
        }

        final profile = snapshot.data;
        if (profile == null || !profile.active) {
          return Scaffold(
            body: StoreEmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Account Not Active',
              subtitle:
                  'Your store account is inactive or missing a profile in public.profiles. Run supabase/create_accounts.sql in Supabase SQL Editor, then tap Retry.',
              action: Wrap(
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _profileFuture = UserProfileService.instance
                          .fetchCurrentProfile();
                    }),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                  FilledButton.icon(
                    onPressed: () => Supabase.instance.client.auth.signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          );
        }

        return HomePage(profile: profile);
      },
    );
  }
}
