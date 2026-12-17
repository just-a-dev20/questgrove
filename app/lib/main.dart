import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'platform.dart';
import 'store.dart';
import 'text.dart';
import 'theme.dart';
import 'ui/achievements.dart';
import 'ui/common.dart';
import 'ui/home.dart';
import 'ui/league.dart';
import 'ui/onboarding.dart';
import 'ui/settings.dart';
import 'ui/tree.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Bricolage Grotesque',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final store = GroveStore(RealPhone());
  await store.load();
  runApp(QuestgroveApp(store: store));
}

class QuestgroveApp extends StatelessWidget {
  const QuestgroveApp({super.key, required this.store});
  final GroveStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
    store: store,
    child: Builder(
      builder: (context) {
        final store = StoreScope.of(context);
        return MaterialApp(
          title: 'Questgrove',
          debugShowCheckedModeBanner: false,
          theme: groveTheme(Brightness.light),
          darkTheme: groveTheme(Brightness.dark),
          themeMode: switch (store.look) {
            AppLook.system => ThemeMode.system,
            AppLook.light => ThemeMode.light,
            AppLook.dark => ThemeMode.dark,
          },
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('de')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          // Older Android versions draw grey and black system bars otherwise.
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            final icons = dark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarBrightness: Theme.of(context).brightness,
                statusBarIconBrightness: icons,
                systemNavigationBarColor: context.grove.ground,
                systemNavigationBarIconBrightness: icons,
              ),
              child: child!,
            );
          },
          home: store.onboarded ? const Shell() : const OnboardingScreen(),
        );
      },
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;
  late final Timer _minute;

  @override
  void initState() {
    super.initState();
    final store = StoreScope.read(context);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(store.refresh());
        unawaited(store.sync());
      },
    );
    _minute = Timer.periodic(
      const Duration(minutes: 1),
      (_) => store.refresh(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(store.refresh(force: true));
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _minute.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final streak = store.game.streakOn(store.today);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          children: [
            BrandMark(size: 26),
            SizedBox(width: 10),
            Text('Questgrove'),
          ],
        ),
        actions: [
          Semantics(
            label: tr(
              '${streak.days} day streak',
              '${streak.days} ${streak.days == 1 ? 'Tag' : 'Tage'} Serie',
            ),
            excludeSemantics: true,
            child: Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  size: 20,
                  color: streak.secured ? g.blossom : g.dim,
                ),
                const SizedBox(width: 3),
                Text('${streak.days}', style: context.type.labelLarge),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            key: const Key('settings'),
            tooltip: tr('Settings', 'Einstellungen'),
            onPressed: () => open(context, const SettingsScreen()),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (_tab) {
        0 => HomeScreen(openLeague: () => setState(() => _tab = 2)),
        1 => const TreeScreen(),
        2 => const LeagueScreen(),
        _ => const AchievementsScreen(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.wb_sunny_outlined),
            label: tr('Today', 'Heute'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.forest_outlined),
            label: tr('Grove', 'Hain'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.eco_outlined),
            label: tr('League', 'Liga'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.emoji_events_outlined),
            label: tr('Achievements', 'Erfolge'),
          ),
        ],
      ),
    );
  }
}
