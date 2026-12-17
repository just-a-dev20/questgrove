import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'account.dart';
import 'area_picker.dart';
import 'common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _steps = 4;
  final _name = TextEditingController();
  final Map<String, Area> _areas = {};
  Pace _pace = Pace.steady;
  int? _reminder;
  int _step = 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _ready => switch (_step) {
    1 => _name.text.trim().isNotEmpty,
    2 => _areas.isNotEmpty,
    _ => true,
  };

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step < _steps - 1) {
      setState(() => _step++);
    } else {
      StoreScope.read(context).finishOnboarding(
        name: _name.text.trim(),
        areas: _areas.values.toList(),
        pace: _pace,
        reminder: _reminder,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.grove;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _step--);
      },
      child: Scaffold(
        appBar: _step == 0
            ? null
            : AppBar(
                leading: BackButton(onPressed: () => setState(() => _step--)),
                title: Bar(_step / (_steps - 1), height: 6),
                actions: const [SizedBox(width: 56)],
              ),
        bottomNavigationBar: BottomAction(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('next'),
                onPressed: _ready ? _next : null,
                child: Text(switch (_step) {
                  0 => tr('Plant your grove', 'Pflanze deinen Hain'),
                  2 when _areas.isNotEmpty => tr(
                    'Continue with ${_areas.length}',
                    'Weiter mit ${_areas.length}',
                  ),
                  3 => tr("Show today's quests", 'Zeig mir die Quests'),
                  _ => tr('Continue', 'Weiter'),
                }),
              ),
              if (_step == 0)
                TextButton(
                  onPressed: () =>
                      open(context, const AccountScreen(startWithLogin: true)),
                  child: Text(
                    tr('I already have an account', 'Ich habe schon ein Konto'),
                  ),
                ),
            ],
          ),
        ),
        body: SafeArea(
          child: switch (_step) {
            0 => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const BrandMark(size: 132),
                    const SizedBox(height: 32),
                    Text(
                      tr(
                        'Small quests grow big skills',
                        'Aus kleinen Quests wachsen große Skills',
                      ),
                      textAlign: TextAlign.center,
                      style: context.type.displaySmall,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      tr(
                        'Choose the areas of your life that should grow. You get three quests a day, and every one makes your grove bigger.',
                        'Wähle, was in deinem Leben wachsen soll. Du bekommst drei Quests am Tag, und jede macht deinen Hain größer.',
                      ),
                      textAlign: TextAlign.center,
                      style: context.type.bodyLarge!.copyWith(color: g.dim),
                    ),
                  ],
                ),
              ),
            ),
            1 => ListView(
              padding: pagePadding(context),
              children: [
                const SizedBox(height: 24),
                Text(
                  tr('What should we call you?', 'Wie heißt du?'),
                  style: context.type.headlineMedium,
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const Key('name'),
                  controller: _name,
                  autofocus: true,
                  maxLength: 30,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _ready ? _next() : null,
                  decoration: InputDecoration(
                    labelText: tr(
                      'First name or nickname',
                      'Vorname oder Spitzname',
                    ),
                    counterText: '',
                  ),
                ),
              ],
            ),
            2 => AreaChooser(
              selected: _areas.keys.toSet(),
              onToggle: (a) => setState(() {
                if (_areas.remove(a.id) == null &&
                    _areas.length < Rules.maxAreas) {
                  _areas[a.id] = a;
                }
              }),
              header: [
                Text(
                  tr('What should grow?', 'Was soll wachsen?'),
                  style: context.type.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  tr(
                    'Three to five areas are a good start. You can change them at any time.',
                    'Drei bis fünf Bereiche sind ein guter Anfang. Du kannst sie jederzeit ändern.',
                  ),
                  style: context.type.bodyLarge!.copyWith(color: g.dim),
                ),
                const SizedBox(height: 18),
              ],
            ),
            _ => ListView(
              padding: pagePadding(context),
              children: [
                const SizedBox(height: 8),
                Text(
                  tr('How fast?', 'Wie schnell?'),
                  style: context.type.headlineMedium,
                ),
                const SizedBox(height: 18),
                for (final p in Pace.values) ...[
                  Panel(
                    onTap: () => setState(() => _pace = p),
                    border: p == _pace ? g.sprout : null,
                    color: p == _pace ? g.sprout.withValues(alpha: .12) : null,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                paceName(p),
                                style: context.type.titleMedium,
                              ),
                              Text(paceText(p), style: context.type.bodySmall),
                            ],
                          ),
                        ),
                        Icon(
                          p == _pace
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: p == _pace ? g.sprout : g.dim,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 18),
                Panel(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    key: const Key('reminder'),
                    title: Text(
                      _reminder == null
                          ? tr('Daily reminder', 'Tägliche Erinnerung')
                          : tr(
                              'Reminder at ${showMinutes(_reminder!)}',
                              'Erinnerung um ${showMinutes(_reminder!)}',
                            ),
                    ),
                    value: _reminder != null,
                    onChanged: (on) async {
                      if (!on) return setState(() => _reminder = null);
                      final time = await pickReminder(context, 18 * 60);
                      if (time != null && mounted) {
                        setState(() => _reminder = time);
                      }
                    },
                  ),
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}
