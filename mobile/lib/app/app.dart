import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme.dart';

/// Root widget for the Nutrivoya mobile app.
class NutrivoyaApp extends ConsumerWidget {
  const NutrivoyaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Nutrivoya',
      debugShowCheckedModeBanner: false,
      theme: NutrivoyaTheme.light(),
      darkTheme: NutrivoyaTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
      // Provide a default snackbar scope for error messaging.
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Keep text scalable but cap to avoid extreme layout breakage.
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.4),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
