import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_widget/home_widget.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:questgrove/main.dart' as app;
import 'package:questgrove/platform.dart';
import 'package:questgrove/store.dart';
import 'package:questgrove/ui/common.dart';

import '../test/support.dart';

/// The computer next to the emulator or simulator. `host.py` runs on port 9000
/// there and the server of this repository on port 8080.
final host = Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';

Future<void> ask(String path) async {
  final res = await http.get(Uri.parse('http://$host:9000$path'));
  expect(res.statusCode, 200, reason: path);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('from the first start to a second phone', (tester) async {
    Future<void> shot(String name) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await ask('/shot/$name');
    }

    Future<void> waitFor(Finder f) async {
      for (var i = 0; i < 150 && f.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(f, findsWidgets);
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder f) async {
      if (f.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          f,
          150,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Future<void> celebrations([String? name]) async {
      while (find.text('Continue').evaluate().isNotEmpty) {
        if (name != null) await shot(name);
        name = null;
        await tap(find.text('Continue'));
      }
    }

    Future<void> tab(String name) async {
      await tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(name),
        ),
      );
    }

    Future<void> back() => tap(find.byType(BackButton));

    Finder key(String name) => find.byKey(Key(name));

    await app.main();
    await waitFor(key('next'));
    await shot('01-welcome');
    await tap(key('next'));
    await tester.enterText(key('name'), 'Robin');
    await tester.pumpAndSettle();
    await tap(key('next'));
    for (final id in ['running', 'reading', 'money']) {
      await tester.scrollUntilVisible(
        key('area_$id'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(key('area_$id'));
    }
    await shot('02-areas');
    await tap(key('next'));
    if (Platform.isAndroid) {
      // iOS asks in a dialog of the system, which this test cannot answer.
      await ask('/allow');
      await tap(key('reminder'));
      await tap(find.text('OK'));
    }
    await shot('03-pace');
    await tap(key('next'));
    await waitFor(key('quest0'));
    await shot('04-today');

    final store = StoreScope.read(tester.element(key('quest0')));
    await tap(key('check0'));
    await celebrations('05-celebration');
    for (final i in [1, 2]) {
      await tester.pump(const Duration(seconds: 5));
      await tap(key('check$i'));
      await celebrations();
    }
    await tap(key('chest'));
    await celebrations('06-chest');
    expect(store.game.perfectDays, 1);
    expect(store.game.chests, 1);
    await store.flushed();

    // The home screen widget reads these values.
    Future<String?> widget(String key) => HomeWidget.getWidgetData<String>(key);
    for (var i = 0; i < 50 && await widget('progress') != '3/3'; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(await widget('progress'), '3/3');
    expect(await widget('day'), store.today);
    expect(await widget('quest0'), isNotEmpty);

    if (Platform.isAndroid) {
      final planned = await FlutterLocalNotificationsPlugin()
          .pendingNotificationRequests();
      expect(planned.length, inInclusiveRange(13, 14));
    }

    await tab('Grove');
    await shot('07-grove');

    // An account on a real server.
    final email = 'robin${DateTime.now().millisecondsSinceEpoch}@example.com';
    await tab('Today');
    await tap(key('settings'));
    await tap(key('connectAccount'));
    if (key('server').evaluate().isNotEmpty) {
      await tester.enterText(key('server'), 'http://$host:8080');
      await tap(key('connect'));
    }
    await waitFor(key('email'));
    await tester.enterText(key('email'), email);
    await tester.enterText(key('password'), 'correct horse');
    await shot('08-account');
    await tap(key('enter'));
    await waitFor(find.text(email));
    expect(store.signedIn, isTrue);
    for (var i = 0; i < 50 && store.pendingCount > 0; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(store.pendingCount, 0);
    expect(store.syncError, isNull);
    await shot('09-settings');
    await back();

    await tab('League');
    await waitFor(find.text('Robin'));
    await shot('10-league');
    await tab('Achievements');
    await shot('11-achievements');

    // The coach, with host.py in the place of OpenRouter.
    await tab('Today');
    await tap(find.text('Ask the coach'));
    await waitFor(find.text('I agree'));
    await tap(find.text('I agree'));
    await tap(find.text('Which quest should I start with?'));
    await waitFor(find.textContaining('Two minutes count'));
    await shot('12-coach');
    await back();
    final ideas = await store.suggestAreas('I want to film with my drone');
    expect(ideas, hasLength(2));

    // The same account on a second phone.
    final dir = Directory.systemTemp.createTempSync('second');
    final second = GroveStore(FakePhone(dir));
    await second.load();
    await second.setServer('http://$host:8080');
    await second.signIn(email, 'correct horse');
    expect(second.name, 'Robin');
    expect(second.game.xp, store.game.xp);
    expect(second.game.activeIds, store.game.activeIds);
    second.addArea(ideas.last);
    await second.sync();
    expect(second.syncError, isNull);
    await second.flushed();
    await store.sync();
    expect(store.game.activeIds, contains(ideas.last.id));

    // A restart finds everything on the disk and in the secure storage.
    await store.flushed();
    final restarted = GroveStore(RealPhone());
    await restarted.load();
    expect(restarted.signedIn, isTrue);
    expect(restarted.game.xp, store.game.xp);
    expect(restarted.game.activeIds, store.game.activeIds);

    store
      ..setLanguage('de')
      ..setLook(AppLook.dark);
    await tester.pumpAndSettle();
    await shot('13-today-german-dark');
    await tap(key('quest1'));
    await shot('14-area-german-dark');
    await back();
    await tab('Liga');
    await waitFor(find.text('Robin'));
    await shot('15-league-german-dark');

    await store.deleteAccount('correct horse');
    expect(store.signedIn, isFalse);
    expect(store.game.perfectDays, 1);
  });
}
