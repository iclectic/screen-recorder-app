import 'package:flutter/material.dart';

import '../../../shared/widgets/async_value_view.dart';

/// Brief splash shown while session restoration is in flight.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            NimiteimWordmark(logoSize: 64, fontSize: 28, showTagline: true),
            SizedBox(height: 32),
            CircularProgressIndicator(strokeCap: StrokeCap.round),
          ],
        ),
      ),
    );
  }
}
