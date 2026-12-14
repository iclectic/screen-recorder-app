import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/features/settings/presentation/settings_page.dart';

import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('sync is off until it is turned on', (tester) async {
    final container = makeTestContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pump();

    final toggle = tester.widget<Switch>(find.byType(Switch));
    expect(toggle.value, isFalse);
    expect(find.textContaining('stay on this device'), findsOneWidget);
    expect(find.textContaining('server can read'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.textContaining('the server can read it'), findsOneWidget);
  });
}
