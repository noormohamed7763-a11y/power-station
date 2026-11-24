import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/navigation/app_shell.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';

void main() {
  runApp(const ProviderScope(child: PowerStationApp()));
}

final class PowerStationApp extends ConsumerWidget {
  const PowerStationApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AuthState authState = ref.watch(authControllerProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'نظام إدارة محطات الكهرباء',
      locale: const Locale('ar', 'YE'),
      supportedLocales: const <Locale>[
        Locale('ar', 'YE'),
        Locale('ar'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      home: switch (authState) {
        AuthAuthenticated(:final AuthSessionUser user) => AppShell(user: user),
        _ => const LoginScreen(),
      },
    );
  }
}
