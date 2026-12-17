import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../text.dart';
import '../theme.dart';
import 'celebrate.dart';
import 'common.dart';
import 'account.dart';

/// Catalog with search. Used in the onboarding and to add areas later.
class AreaChooser extends StatefulWidget {
  const AreaChooser({
    super.key,
    required this.selected,
    required this.onToggle,
    this.hidden = const {},
    this.header = const [],
  });
  final Set<String> selected;
  final Set<String> hidden;
  final void Function(Area area) onToggle;
  final List<Widget> header;

  @override
  State<AreaChooser> createState() => _AreaChooserState();
}

class _AreaChooserState extends State<AreaChooser> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final g = context.grove, q = _query.trim().toLowerCase();
    final hits = [
      for (final a in catalog.values)
        if (!widget.hidden.contains(a.id) &&
            (q.isEmpty ||
                a.name.en.toLowerCase().contains(q) ||
                a.name.de.toLowerCase().contains(q)))
          a,
    ];
    return ListView(
      padding: pagePadding(context, bottom: 120),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        ...widget.header,
        TextField(
          key: const Key('search'),
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: tr(
              'Search ${catalog.length} areas',
              '${catalog.length} Bereiche durchsuchen',
            ),
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        if (hits.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              tr(
                'No area with this name. You can create your own.',
                'Kein Bereich mit diesem Namen. Du kannst einen eigenen erstellen.',
              ),
              textAlign: TextAlign.center,
              style: context.type.bodyLarge,
            ),
          ),
        for (final MapEntry(key: id, value: name) in categories.entries)
          if (hits.where((a) => a.category == id).toList() case final list
              when list.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(name.t, style: context.type.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in list)
                  FilterChip(
                    key: Key('area_${a.id}'),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    avatar: Icon(
                      iconFor(a.icon),
                      size: 18,
                      color: widget.selected.contains(a.id)
                          ? g.onSprout
                          : g.sprout,
                    ),
                    label: Text(a.name.t),
                    labelStyle: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: widget.selected.contains(a.id)
                          ? g.onSprout
                          : g.ink,
                    ),
                    showCheckmark: false,
                    selected: widget.selected.contains(a.id),
                    selectedColor: g.sprout,
                    backgroundColor: g.surface,
                    side: BorderSide(
                      color: widget.selected.contains(a.id) ? g.sprout : g.line,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 9,
                    ),
                    onSelected: (_) => widget.onToggle(a),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}

/// Plants [areas] in the grove. Says so when there is no room left.
Future<void> plant(BuildContext context, List<Area> areas) async {
  final store = StoreScope.read(context);
  final free = Rules.maxAreas - store.game.activeIds.length;
  for (final a in areas.take(free)) {
    store.addArea(a);
  }
  if (areas.length > free) {
    snack(
      context,
      tr(
        'A grove has room for ${Rules.maxAreas} areas. Remove one first.',
        'In einen Hain passen ${Rules.maxAreas} Bereiche. Entferne zuerst einen.',
      ),
    );
  }
  await celebrate(context);
}

class AreaPickerScreen extends StatelessWidget {
  const AreaPickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    Future<void> add(List<Area> areas) async {
      await plant(context, areas);
      if (context.mounted) Navigator.pop(context);
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr('Add an area', 'Bereich hinzufügen'))),
      body: AreaChooser(
        selected: const {},
        hidden: store.game.activeIds.toSet(),
        onToggle: (a) => add([a]),
        header: [
          Row(
            children: [
              Expanded(
                child: _Way(
                  key: const Key('ownArea'),
                  icon: Icons.edit_outlined,
                  text: tr('Create your own', 'Selbst erstellen'),
                  onTap: () async {
                    final area = await open<Area>(
                      context,
                      const AreaEditorScreen(),
                    );
                    if (area != null && context.mounted) await add([area]);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Way(
                  icon: Icons.auto_awesome_outlined,
                  text: tr('From your goals', 'Aus deinen Zielen'),
                  onTap: () async {
                    final areas = await open<List<Area>>(
                      context,
                      const GoalsScreen(),
                    );
                    if (areas != null && context.mounted) await add(areas);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _Way extends StatelessWidget {
  const _Way({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
  });
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconBadge(icon, color: context.grove.blossom, size: 40),
        const SizedBox(height: 10),
        Text(text, style: context.type.titleMedium),
      ],
    ),
  );
}

class AreaEditorScreen extends StatefulWidget {
  const AreaEditorScreen({super.key});

  @override
  State<AreaEditorScreen> createState() => _AreaEditorScreenState();
}

class _AreaEditorScreenState extends State<AreaEditorScreen> {
  final _name = TextEditingController();
  final _practices = List.generate(5, (_) => TextEditingController());
  final _milestones = List.generate(3, (_) => TextEditingController());
  final _efforts = [
    Effort.easy,
    Effort.easy,
    Effort.medium,
    Effort.medium,
    Effort.hard,
  ];
  String _icon = 'star';
  bool _sensitive = false;

  @override
  void dispose() {
    for (final c in [_name, ..._practices, ..._milestones]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final practices = [
      for (var i = 0; i < 5; i++)
        if (_practices[i].text.trim().isNotEmpty)
          (_practices[i].text, _efforts[i]),
    ];
    if (_name.text.trim().isEmpty || practices.length < 3) {
      snack(
        context,
        tr(
          'Enter a name and at least three practices.',
          'Gib einen Namen und mindestens drei Übungen ein.',
        ),
      );
      return;
    }
    Navigator.pop(
      context,
      Area.custom(
        id: GroveStore.newAreaId(),
        name: _name.text,
        icon: _icon,
        sensitive: _sensitive,
        practices: practices,
        milestones: [
          for (final m in _milestones)
            if (m.text.trim().isNotEmpty) m.text,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.grove;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Your own area', 'Eigener Bereich'))),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          key: const Key('saveArea'),
          onPressed: _save,
          child: Text(tr('Plant it', 'Einpflanzen')),
        ),
      ),
      body: ListView(
        padding: pagePadding(context),
        children: [
          TextField(
            key: const Key('areaName'),
            controller: _name,
            maxLength: Area.maxName,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: tr('Name', 'Name'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final key in areaIcons)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: IconButton(
                      isSelected: key == _icon,
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(48),
                        backgroundColor: key == _icon ? g.sprout : g.surface,
                        foregroundColor: key == _icon ? g.onSprout : g.dim,
                      ),
                      onPressed: () => setState(() => _icon = key),
                      icon: Icon(iconFor(key)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(tr('Practices', 'Übungen'), style: context.type.titleLarge),
          const SizedBox(height: 4),
          Text(
            tr(
              'Things you can do in one day and repeat. Enter three to five.',
              'Dinge, die an einem Tag gehen und sich wiederholen lassen. Gib drei bis fünf ein.',
            ),
            style: context.type.bodySmall,
          ),
          for (var i = 0; i < 5; i++) ...[
            const SizedBox(height: 14),
            TextField(
              key: Key('practice$i'),
              controller: _practices[i],
              maxLength: Area.maxText,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('Practice ${i + 1}', 'Übung ${i + 1}'),
                counterText: '',
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: DropdownButton(
                    value: _efforts[i],
                    underline: const SizedBox(),
                    items: [
                      for (final e in Effort.values)
                        DropdownMenuItem(value: e, child: Text(effortName(e))),
                    ],
                    onChanged: (e) => setState(() => _efforts[i] = e!),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          Text(
            tr('Milestones', 'Meilensteine'),
            style: context.type.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Goals you reach once. You can leave them out.',
              'Ziele, die du einmal erreichst. Du kannst sie weglassen.',
            ),
            style: context.type.bodySmall,
          ),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _milestones[i],
              maxLength: Area.maxText,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('Milestone ${i + 1}', 'Meilenstein ${i + 1}'),
                counterText: '',
              ),
            ),
          ],
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _sensitive,
            onChanged: (v) => setState(() => _sensitive = v),
            title: Text(tr('Sensitive topic', 'Sensibles Thema')),
            subtitle: Text(
              tr(
                'Health, sex life or beliefs. It leaves this device only with your consent.',
                'Gesundheit, Sexualleben oder Glaube. Er verlässt dieses Gerät nur mit deiner Zustimmung.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Turns goals in free text into areas with the AI of the server.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final _goals = TextEditingController();
  List<Area> _areas = [];
  final Set<String> _chosen = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _goals.text = StoreScope.read(context).goals;
  }

  @override
  void dispose() {
    _goals.dispose();
    super.dispose();
  }

  Future<void> _suggest() async {
    final store = StoreScope.read(context);
    final text = _goals.text.trim();
    if (text.length < 3) {
      snack(
        context,
        tr('Write down a goal first.', 'Schreib zuerst ein Ziel auf.'),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    await guarded(context, () async {
      final areas = await store.suggestAreas(text);
      store.updateProfile(goals: text);
      _areas = [
        for (final a in areas)
          if (!store.game.activeIds.contains(a.id)) a,
      ];
      _chosen
        ..clear()
        ..addAll(_areas.map((a) => a.id));
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    if (!store.signedIn || !store.coachOk) {
      return Scaffold(
        appBar: AppBar(),
        body: store.signedIn ? const CoachConsent() : const NeedsAccount(),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(tr('From your goals', 'Aus deinen Zielen'))),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: _busy || (_areas.isNotEmpty && _chosen.isEmpty)
              ? null
              : _areas.isEmpty
              ? _suggest
              : () => Navigator.pop(context, [
                  for (final a in _areas)
                    if (_chosen.contains(a.id)) a,
                ]),
          child: Text(
            _areas.isEmpty
                ? tr('Suggest areas', 'Bereiche vorschlagen')
                : tr(
                    'Plant ${_chosen.length} areas',
                    '${_chosen.length} Bereiche einpflanzen',
                  ),
          ),
        ),
      ),
      body: ListView(
        padding: pagePadding(context),
        children: [
          TextField(
            controller: _goals,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _areas = []),
            decoration: InputDecoration(
              hintText: tr(
                'For example: learn Italian, run a half marathon and finally repair my bike.',
                'Zum Beispiel: Italienisch lernen, einen Halbmarathon laufen und endlich mein Rad reparieren.',
              ),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
          for (final a in _areas) ...[
            const SizedBox(height: 10),
            Panel(
              onTap: () => setState(
                () => _chosen.contains(a.id)
                    ? _chosen.remove(a.id)
                    : _chosen.add(a.id),
              ),
              child: Row(
                children: [
                  IconBadge(iconFor(a.icon)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.name.t, style: context.type.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          a.practices.map((p) => p.text.t).join('\n'),
                          style: context.type.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IgnorePointer(
                    child: Checkbox(
                      value: _chosen.contains(a.id),
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
