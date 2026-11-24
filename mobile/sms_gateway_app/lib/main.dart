import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/gateway_theme.dart';
import 'features/gateway/presentation/gateway_console_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PowerStationSmsGatewayApp()));
}

final class PowerStationSmsGatewayApp extends StatelessWidget {
  const PowerStationSmsGatewayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بوابة رسائل المحطة',
      debugShowCheckedModeBanner: false,
      theme: GatewayTheme.light(),
      locale: const Locale('ar', 'YE'),
      supportedLocales: const <Locale>[
        Locale('ar', 'YE'),
        Locale('ar'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: GatewayConsoleScreen(),
      ),
    );
  }
}
