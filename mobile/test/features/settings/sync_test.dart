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
    await tester.pumpAndSettle();

    expect(find.text('Sync passphrase'), findsOneWidget);
    expect(find.textContaining('does not send it'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.enterText(find.byType(TextField).at(0), 'correct horse');
    await tester.enterText(find.byType(TextField).at(1), 'correct horse');
    await tester.tap(find.text('Lock notes'));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.textContaining('cannot read it'), findsOneWidget);
    expect(find.textContaining('server can read'), findsNothing);
  });
}
