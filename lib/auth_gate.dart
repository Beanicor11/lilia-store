import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_role_gate.dart';
import 'login.dart';
import 'widgets/store_ui.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: StoreLoadingView(label: 'Checking your store session…'),
          );
        }

        if (snapshot.data?.session != null) {
          return const AppRoleGate();
        }

        return const LoginScreen();
      },
    );
  }
}
