import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:questgrove/main.dart';
import 'package:questgrove/store.dart';

import 'support.dart';

void main() {
  late Directory dir;
  setUpAll(loadFonts);
  setUp(() => dir = Directory.systemTemp.createTempSync('questgrove'));
  tearDown(() async {
    // The last files are still being written outside of the test's fake time.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    dir.deleteSync(recursive: true);
  });

  for (final size in [const Size(320, 568), const Size(412, 915)]) {
    testWidgets('first day on ${size.width.toInt()} wide', (tester) async {
      tester.view
        ..physicalSize = size * 2
        ..devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = size.width < 400
          ? 1.3
          : 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = GroveStore(
        FakePhone(dir),
        clock: () => DateTime(2026, 12, 16, 9),
      );
      await tester.runAsync(store.load);
      await tester.pumpWidget(QuestgroveApp(store: store));
      Future<void> tap(Finder f) async {
        if (f.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            f,
            120,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(const Key('next')));
      await tester.enterText(find.byKey(const Key('name')), 'Ada');
      await tester.pump();
      await tap(find.byKey(const Key('next')));
      for (final id in ['running', 'reading', 'money']) {
        await tester.scrollUntilVisible(
          find.byKey(Key('area_$id')),
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tap(find.byKey(Key('area_$id')));
      }
      await tap(find.byKey(const Key('next')));
      await tap(find.byKey(const Key('next')));
      for (var i = 0; i < 3; i++) {
        await tap(find.byKey(Key('check$i')));
        // The message about the XP would cover the next quest.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        while (find.text('Continue').evaluate().isNotEmpty) {
          await tap(find.text('Continue'));
        }
      }
      expect(store.game.perfectDays, 1);
      await tap(find.byKey(const Key('chest')));
      while (find.text('Continue').evaluate().isNotEmpty) {
        await tap(find.text('Continue'));
      }
      expect(store.game.chests, 1);

      for (final tab in ['Grove', 'League', 'Achievements', 'Today']) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
      await tap(find.byKey(const Key('settings')));
      expect(tester.takeException(), isNull);
      await tap(find.byKey(const Key('connectAccount')));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
