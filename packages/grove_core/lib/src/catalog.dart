import 'catalog_data.dart';

/// A text in both languages of the app.
class Loc {
  const Loc(this.en, this.de);
  const Loc.same(String text) : en = text, de = text;
  final String en;
  final String de;
  String of(String lang) => lang == 'de' ? de : en;

  static Loc parse(String line) {
    final i = line.indexOf('|');
    return Loc(line.substring(0, i).trim(), line.substring(i + 1).trim());
  }
}

enum Effort { easy, medium, hard }

class Practice {
  const Practice(this.text, this.effort);
  final Loc text;
  final Effort effort;
}

const categories = {
  'body': Loc('Body', 'Körper'),
  'health': Loc('Health', 'Gesundheit'),
  'mind': Loc('Mind', 'Kopf & Alltag'),
  'learn': Loc('Learning', 'Lernen'),
  'language': Loc('Languages', 'Sprachen'),
  'work': Loc('Work & Money', 'Arbeit & Geld'),
  'create': Loc('Creativity', 'Kreativität'),
  'music': Loc('Music', 'Musik'),
  'home': Loc('Home', 'Zuhause'),
  'social': Loc('People', 'Menschen'),
  'explore': Loc('Explore', 'Entdecken'),
  'custom': Loc('Your own', 'Eigene'),
};

class Area {
  const Area({
    required this.id,
    required this.name,
    required this.icon,
    required this.category,
    required this.practices,
    required this.milestones,
    this.sensitive = false,
  });

  final String id;
  final Loc name;
  final String icon;
  final String category;
  final List<Practice> practices;
  final List<Loc> milestones;

  /// Can reveal something about health, sex life or beliefs.
  final bool sensitive;

  bool get custom => category == 'custom';

  static const maxName = 40;
  static const maxText = 100;
  static final _idPattern = RegExp(r'^c_[a-z0-9]{4,32}$');

  /// Builds a user-defined area. Throws [FormatException] on invalid input.
  factory Area.custom({
    required String id,
    required String name,
    String icon = 'star',
    bool sensitive = false,
    required List<(String, Effort)> practices,
    List<String> milestones = const [],
  }) {
    String clean(String s, int max) {
      final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (t.isEmpty || t.length > max) throw const FormatException('text');
      return t;
    }

    if (!_idPattern.hasMatch(id)) throw const FormatException('id');
    if (practices.length < 3 || practices.length > 5) {
      throw const FormatException('practices');
    }
    if (milestones.length > 3) throw const FormatException('milestones');
    return Area(
      id: id,
      name: Loc.same(clean(name, maxName)),
      icon: areaIcons.contains(icon) ? icon : 'star',
      category: 'custom',
      sensitive: sensitive,
      practices: [
        for (final (text, effort) in practices)
          Practice(Loc.same(clean(text, maxText)), effort),
      ],
      milestones: [for (final m in milestones) Loc.same(clean(m, maxText))],
    );
  }

  /// Reads a user-defined area. Throws [FormatException] on invalid input.
  static Area customFromJson(String id, Object? json) {
    try {
      final m = json as Map<String, dynamic>;
      return Area.custom(
        id: id,
        name: m['name'] as String,
        icon: m['icon'] as String? ?? 'star',
        sensitive: m['sensitive'] as bool? ?? false,
        practices: [
          for (final p in m['practices'] as List)
            (
              (p as Map)['text'] as String,
              Effort.values.byName(p['effort'] as String),
            ),
        ],
        milestones: [
          for (final s in m['milestones'] as List? ?? []) s as String,
        ],
      );
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('area');
    }
  }

  Map<String, dynamic> customToJson() => {
    'name': name.en,
    'icon': icon,
    if (sensitive) 'sensitive': true,
    'practices': [
      for (final p in practices) {'text': p.text.en, 'effort': p.effort.name},
    ],
    'milestones': [for (final m in milestones) m.en],
  };
}

/// Icon keys that the app can draw.
final Set<String> areaIcons = {for (final a in catalog.values) a.icon};

final Map<String, Area> catalog = _parse();

Map<String, Area> _parse() {
  final out = <String, Area>{};
  void add(
    String id,
    Loc name,
    String icon,
    String category,
    List<String> lines, {
    bool sensitive = false,
  }) {
    assert(lines.length == 8, id);
    const efforts = [
      Effort.easy,
      Effort.easy,
      Effort.medium,
      Effort.medium,
      Effort.hard,
    ];
    out[id] = Area(
      id: id,
      name: name,
      icon: icon,
      category: category,
      sensitive: sensitive,
      practices: [
        for (var i = 0; i < 5; i++) Practice(Loc.parse(lines[i]), efforts[i]),
      ],
      milestones: [for (final l in lines.skip(5)) Loc.parse(l)],
    );
  }

  for (final block in catalogSource.split('\n# ').map((b) => b.trim())) {
    final lines = block.replaceFirst('# ', '').split('\n');
    final head = lines.first.split('|');
    add(
      head[0],
      Loc(head[1], head[2]),
      head[3],
      head[4],
      lines.sublist(1),
      sensitive: head.length > 5,
    );
  }
  void fromTemplate(String list, String template, String icon, String cat) {
    for (final entry in list.split(';')) {
      final [id, en, de] = entry.split('|');
      final text = template.replaceAll('{en}', en).replaceAll('{de}', de);
      add(id, Loc(en, de), icon, cat, text.trim().split('\n'));
    }
  }

  fromTemplate(languageAreas, languageTemplate, 'language', 'language');
  fromTemplate(instrumentAreas, instrumentTemplate, 'music', 'music');
  fromTemplate(sportAreas, sportTemplate, 'ball', 'body');
  return out;
}

final List<Loc> weeklyChallenges = [
  for (final l in challengeSource.trim().split('\n')) Loc.parse(l),
];
