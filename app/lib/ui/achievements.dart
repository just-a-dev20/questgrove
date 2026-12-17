import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'common.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final got = store.game.achievements;
    final order = got.keys.toList();
    final unlocked = [
      for (final id in order.reversed)
        achievements.firstWhere((a) => a.id == id),
    ];
    final locked = [
      for (final a in achievements)
        if (!got.containsKey(a.id)) a,
    ];
    return ListView(
      padding: pagePadding(context),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                tr(
                  '${got.length} of ${achievements.length} achievements',
                  '${got.length} von ${achievements.length} Erfolgen',
                ),
                style: context.type.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: tr('Share', 'Teilen'),
              onPressed: () => store.phone.share(
                tr(
                  'I have unlocked ${got.length} of ${achievements.length} achievements in Questgrove.',
                  'Ich habe in Questgrove ${got.length} von ${achievements.length} Erfolgen freigeschaltet.',
                ),
              ),
              icon: const Icon(Icons.ios_share),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Bar(got.length / achievements.length, color: g.blossom),
        const SizedBox(height: 24),
        for (final a in unlocked) ...[
          _Row(a, day: got[a.id]),
          const SizedBox(height: 8),
        ],
        if (unlocked.isNotEmpty) const SizedBox(height: 20),
        Text(tr('Still ahead', 'Noch vor dir'), style: context.type.titleLarge),
        const SizedBox(height: 12),
        for (final a in locked) ...[_Row(a), const SizedBox(height: 8)],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.achievement, {this.day});
  final Achievement achievement;
  final String? day;

  @override
  Widget build(BuildContext context) {
    final g = context.grove, got = day != null;
    return Panel(
      color: got ? null : Colors.transparent,
      child: Row(
        children: [
          IconBadge(iconFor(achievement.icon), color: got ? g.blossom : g.dim),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.name.t,
                  style: context.type.titleMedium!.copyWith(
                    color: got ? g.ink : g.dim,
                  ),
                ),
                Text(achievement.text.t, style: context.type.bodySmall),
              ],
            ),
          ),
          if (got) ...[
            const SizedBox(width: 10),
            Text(showDay(day!), style: context.type.bodySmall),
          ],
        ],
      ),
    );
  }
}
