import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'celebrate.dart';
import 'common.dart';

class AreaScreen extends StatelessWidget {
  const AreaScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), game = store.game;
    final area = game.areas[id], p = game.progress[id];
    if (area == null || p == null) return const Scaffold();
    final level = levelFor(p.xp, Rules.areaLevelCost);
    final active = game.activeIds.contains(id);
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (active)
            PopupMenuButton<void>(
              itemBuilder: (_) => [
                PopupMenuItem(
                  onTap: () async {
                    if (await confirm(
                          context,
                          title: tr(
                            'Remove ${area.name.t}?',
                            '${area.name.t} entfernen?',
                          ),
                          text: tr(
                            'There will be no more quests from this area. Your XP and skills stay and come back when you add it again.',
                            'Aus diesem Bereich kommen keine Quests mehr. XP und Skills bleiben und sind wieder da, wenn du ihn neu hinzufügst.',
                          ),
                          action: tr('Remove', 'Entfernen'),
                        ) &&
                        context.mounted) {
                      store.removeArea(id);
                      Navigator.pop(context);
                    }
                  },
                  child: Text(tr('Remove area', 'Bereich entfernen')),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: pagePadding(context),
        children: [
          Row(
            children: [
              IconBadge(iconFor(area.icon), size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(area.name.t, style: context.type.headlineMedium),
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        'Level ${level.level}, ${p.skills} of ${skillCount(area)} skills',
                        'Level ${level.level}, ${p.skills} von ${skillCount(area)} Skills',
                      ),
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Bar(level.into / level.need),
          if (area.category == 'health' || area.sensitive) ...[
            const SizedBox(height: 16),
            Text(
              tr(
                'These are general ideas, not medical advice. Talk to a professional about health questions.',
                'Das sind allgemeine Ideen, kein ärztlicher Rat. Sprich bei Gesundheitsfragen mit Fachleuten.',
              ),
              style: context.type.bodySmall,
            ),
          ],
          const SizedBox(height: 28),
          Text(tr('Branches', 'Äste'), style: context.type.titleLarge),
          const SizedBox(height: 4),
          Text(
            tr(
              'Each practice grows a branch. After 1, 3, 7, 15 and 30 times you learn its next skill.',
              'Jede Übung lässt einen Ast wachsen. Nach 1, 3, 7, 15 und 30 Mal lernst du den nächsten Skill.',
            ),
            style: context.type.bodySmall,
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < area.practices.length; i++) ...[
            _Branch(area: area, index: i),
            const SizedBox(height: 10),
          ],
          if (area.milestones.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              tr('Milestones', 'Meilensteine'),
              style: context.type.titleLarge,
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < area.milestones.length; i++) ...[
              _Milestone(area: area, index: i),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _Branch extends StatelessWidget {
  const _Branch({required this.area, required this.index});
  final Area area;
  final int index;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final PracticeRef ref = (area: area.id, practice: index);
    final practice = area.practices[index];
    final progress = store.game.progress[area.id]!;
    final count = progress.counts[index], tier = progress.tiersOf(index);
    final done = store.game.isDone(store.today, ref);
    final next = tier < Rules.tierCounts.length ? Rules.tierCounts[tier] : null;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(practice.text.t, style: context.type.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      next == null
                          ? tr(
                              '${effortName(practice.effort)}, done $count times, mastered',
                              '${effortName(practice.effort)}, $count-mal gemacht, gemeistert',
                            )
                          : tr(
                              '${effortName(practice.effort)}, $count of $next times',
                              '${effortName(practice.effort)}, $count von $next Mal',
                            ),
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              done
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(
                        Icons.check_circle,
                        color: g.sprout,
                        semanticLabel: tr('Done today', 'Heute gemacht'),
                      ),
                    )
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => practise(context, ref),
                      child: Text(tr('Did it', 'Gemacht')),
                    ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var t = 0; t < Rules.tierCounts.length; t++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Column(
                        children: [
                          Bar(
                            count / Rules.tierCounts[t] >= 1
                                ? 1
                                : t == tier
                                ? (count -
                                          (t == 0
                                              ? 0
                                              : Rules.tierCounts[t - 1])) /
                                      (Rules.tierCounts[t] -
                                          (t == 0
                                              ? 0
                                              : Rules.tierCounts[t - 1]))
                                : 0,
                            height: 6,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tierNames[t],
                            style: context.type.bodySmall!.copyWith(
                              fontSize: 12,
                              color: t < tier ? g.sprout : g.dim,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Milestone extends StatelessWidget {
  const _Milestone({required this.area, required this.index});
  final Area area;
  final int index;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final p = store.game.progress[area.id]!;
    final day = p.milestones[index];
    final ready = day == null && p.milestoneOpen(index);
    final missing = Rules.milestoneNeeds[index] - p.branchSkills;
    return Panel(
      child: Row(
        children: [
          IconBadge(
            day != null ? Icons.local_florist : Icons.local_florist_outlined,
            color: day != null || ready ? g.blossom : g.dim,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  area.milestones[index].t,
                  style: context.type.titleMedium!.copyWith(
                    color: day != null || ready ? g.ink : g.dim,
                  ),
                ),
                Text(
                  day != null
                      ? tr(
                          'Reached on ${showDay(day)}',
                          'Erreicht am ${showDay(day)}',
                        )
                      : ready
                      ? '+${Rules.milestoneXp[index]} XP'
                      : missing > 0
                      ? tr(
                          'Opens with $missing more skills in this area',
                          'Öffnet sich mit $missing weiteren Skills in diesem Bereich',
                        )
                      : tr(
                          'Opens after the previous milestone',
                          'Öffnet sich nach dem vorigen Meilenstein',
                        ),
                  style: context.type.bodySmall,
                ),
              ],
            ),
          ),
          if (ready)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: () async {
                if (await confirm(
                      context,
                      title: tr('Milestone reached?', 'Meilenstein erreicht?'),
                      text: area.milestones[index].t,
                      action: tr('Yes, reached', 'Ja, erreicht'),
                    ) &&
                    context.mounted) {
                  final before = store.game.xp;
                  store.reachMilestone(area.id, index);
                  await celebrate(context, gained: store.game.xp - before);
                }
              },
              child: Text(tr('Reached', 'Erreicht')),
            ),
        ],
      ),
    );
  }
}
