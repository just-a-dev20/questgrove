import 'dart:async';

import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'area.dart';
import 'area_picker.dart';
import 'celebrate.dart';
import 'coach.dart';
import 'common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.openLeague});
  final VoidCallback openLeague;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), game = store.game, g = context.grove;
    final day = game.dayRecord(store.today);
    final done = day.quests.where(day.done.contains).length;
    final week = weekOfDay(store.today);
    final lucky = Rules.isLuckyDay(game.seed, store.today);
    final hour = store.clock().hour;
    final greeting = hour < 5
        ? tr('Still up', 'Noch wach')
        : hour < 11
        ? tr('Good morning', 'Guten Morgen')
        : hour < 18
        ? tr('Hello', 'Hallo')
        : tr('Good evening', 'Guten Abend');
    return ListView(
      padding: pagePadding(context),
      children: [
        Text('$greeting, ${store.name}', style: context.type.headlineMedium),
        const SizedBox(height: 16),
        const _StreakPanel(),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: _LevelPanel()),
              const SizedBox(width: 12),
              Expanded(child: _LeaguePanel(onTap: openLeague)),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                tr("Today's quests", 'Quests für heute'),
                style: context.type.titleLarge,
              ),
            ),
            if (day.quests.isNotEmpty)
              Text(
                tr(
                  '$done of ${day.quests.length}',
                  '$done von ${day.quests.length}',
                ),
                style: context.type.bodySmall,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (lucky || game.boostLeft > 0) ...[
          _BonusBanner(lucky: lucky, boost: game.boostLeft),
          const SizedBox(height: 10),
        ],
        if (store.planning && day.quests.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (day.quests.isEmpty)
          Panel(
            child: Column(
              children: [
                Text(
                  tr(
                    'Quests come from the areas in your grove. Plant the first one.',
                    'Quests kommen aus den Bereichen in deinem Hain. Pflanze den ersten.',
                  ),
                  textAlign: TextAlign.center,
                  style: context.type.bodyLarge,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => open(context, const AreaPickerScreen()),
                  child: Text(tr('Add an area', 'Bereich hinzufügen')),
                ),
              ],
            ),
          )
        else
          for (final (i, q) in day.quests.indexed) ...[
            QuestTile(index: i, quest: q),
            const SizedBox(height: 10),
          ],
        if (day.questsDone) ...[
          if (day.chest == null)
            Panel(
              key: const Key('chest'),
              color: g.sun.withValues(alpha: .13),
              border: g.sun,
              onTap: () => revealChest(context),
              child: Row(
                children: [
                  IconBadge(Icons.redeem, color: g.sun),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      tr('Open your chest', 'Öffne deine Truhe'),
                      style: context.type.titleMedium,
                    ),
                  ),
                  Icon(Icons.chevron_right, color: g.sun),
                ],
              ),
            )
          else
            const _NextQuests(),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 18),
        Text(
          tr('Challenge of the week', 'Challenge der Woche'),
          style: context.type.titleLarge,
        ),
        const SizedBox(height: 12),
        _WeeklyPanel(week: week),
        const SizedBox(height: 28),
        Panel(
          onTap: () => open(context, const CoachScreen()),
          child: Row(
            children: [
              IconBadge(Icons.forum_outlined, color: g.blossom),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Ask the coach', 'Frag den Coach'),
                      style: context.type.titleMedium,
                    ),
                    Text(
                      tr(
                        'An AI that knows your grove helps when you are stuck.',
                        'Eine KI, die deinen Hain kennt, hilft dir weiter.',
                      ),
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: g.dim),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakPanel extends StatelessWidget {
  const _StreakPanel();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final streak = store.game.streakOn(store.today);
    final text = streak.secured
        ? tr('Secured for today', 'Für heute gesichert')
        : streak.days == 0
        ? tr('One quest starts a streak', 'Eine Quest startet eine Serie')
        : tr('One quest keeps it alive', 'Eine Quest hält sie am Leben');
    return Panel(
      child: Column(
        children: [
          Row(
            children: [
              IconBadge(
                Icons.local_fire_department,
                color: streak.secured ? g.blossom : g.dim,
                size: 52,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      streak.days == 1
                          ? tr('1 day streak', '1 Tag Serie')
                          : tr(
                              '${streak.days} day streak',
                              '${streak.days} Tage Serie',
                            ),
                      style: context.type.titleLarge,
                    ),
                    Text(text, style: context.type.bodySmall),
                  ],
                ),
              ),
              Tooltip(
                triggerMode: TooltipTriggerMode.tap,
                message: tr(
                  'Each shield covers one missed day.',
                  'Jeder Schutz fängt einen verpassten Tag ab.',
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 20, color: g.dim),
                      const SizedBox(width: 4),
                      Text(
                        '${streak.shields}',
                        style: context.type.labelLarge!.copyWith(color: g.dim),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 6; i >= 0; i--)
                Expanded(child: _DayLeaf(day: addDays(store.today, -i))),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayLeaf extends StatelessWidget {
  const _DayLeaf({required this.day});
  final String day;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final record = store.game.dayRecord(day);
    final letters = tr('MTWTFSS', 'MDMDFSS');
    final active = record.xp > 0;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          height: 26,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: record.questsDone
                ? g.sprout
                : active
                ? g.sprout.withValues(alpha: .45)
                : g.raised,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
              topRight: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          letters[parseDay(day).weekday - 1],
          style: context.type.bodySmall!.copyWith(
            fontSize: 12,
            fontWeight: day == store.today ? FontWeight.w800 : null,
            color: day == store.today ? g.ink : g.dim,
          ),
        ),
      ],
    );
  }
}

class _LevelPanel extends StatelessWidget {
  const _LevelPanel();

  @override
  Widget build(BuildContext context) {
    final level = StoreScope.of(context).game.level;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Level ${level.level}', style: context.type.titleMedium),
          Text(rankFor(level.level).t, style: context.type.bodySmall),
          const SizedBox(height: 12),
          Bar(level.into / level.need),
          const SizedBox(height: 6),
          Text(
            tr(
              '${level.need - level.into} XP to go',
              'Noch ${level.need - level.into} XP',
            ),
            style: context.type.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LeaguePanel extends StatelessWidget {
  const _LeaguePanel({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final league = StoreScope.of(context).league;
    final tier = league?['tier'] as int? ?? 0;
    final place =
        (league?['members'] as List?)?.indexWhere((m) => m['you'] == true) ??
        -1;
    return Panel(
      onTap: onTap,
      child: Row(
        children: [
          LeagueCrest(tier, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  league == null
                      ? tr('Weekly league', 'Wochenliga')
                      : leagueTiers[tier].t,
                  style: context.type.titleMedium,
                ),
                Text(
                  place < 0
                      ? tr('Take part', 'Mitmachen')
                      : tr('Place ${place + 1}', 'Platz ${place + 1}'),
                  style: context.type.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BonusBanner extends StatelessWidget {
  const _BonusBanner({required this.lucky, required this.boost});
  final bool lucky;
  final int boost;

  @override
  Widget build(BuildContext context) {
    final g = context.grove;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: g.sun.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            lucky ? Icons.casino_outlined : Icons.rocket_launch_outlined,
            color: g.sun,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              [
                if (lucky)
                  tr(
                    'Lucky day: quests bring double XP',
                    'Glückstag: Quests bringen doppelte XP',
                  ),
                if (boost > 0)
                  tr(
                    'Boost: double XP for $boost more quests',
                    'Boost: doppelte XP für noch $boost Quests',
                  ),
              ].join('\n'),
              style: context.type.titleMedium!.copyWith(fontSize: 14.5),
            ),
          ),
        ],
      ),
    );
  }
}

class QuestTile extends StatelessWidget {
  const QuestTile({super.key, required this.index, required this.quest});
  final int index;
  final PracticeRef quest;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), game = store.game, g = context.grove;
    final area = game.areas[quest.area]!;
    final practice = area.practices[quest.practice];
    final done = game.isDone(store.today, quest);
    var xp = Rules.questXp[practice.effort]!;
    if (Rules.isLuckyDay(game.seed, store.today)) xp *= Rules.luckyFactor;
    if (game.boostLeft > 0) xp *= Rules.boostFactor;
    Future<void> undo() async {
      if (await confirm(
        context,
        title: tr('Take it back?', 'Zurücknehmen?'),
        text: tr(
          'The quest is open again and its XP are gone.',
          'Die Quest ist wieder offen und ihre XP sind weg.',
        ),
        action: tr('Take back', 'Zurücknehmen'),
      )) {
        store.undo(quest);
      }
    }

    void toggle() => done ? undo() : practise(context, quest);

    return Panel(
      key: Key('quest$index'),
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
      onTap: () => open(context, AreaScreen(area.id)),
      child: Row(
        children: [
          // Separate from the card, which opens the area.
          Semantics(
            container: true,
            checked: done,
            label: practice.text.t,
            onTap: toggle,
            excludeSemantics: true,
            child: IconButton(
              key: Key('check$index'),
              iconSize: 32,
              color: done ? g.sprout : g.dim,
              onPressed: toggle,
              icon: Icon(done ? Icons.check_circle : Icons.circle_outlined),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  practice.text.t,
                  style: context.type.titleMedium!.copyWith(
                    color: done ? g.dim : g.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(iconFor(area.icon), size: 16, color: g.dim),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        done ? area.name.t : '${area.name.t}, +$xp XP',
                        overflow: TextOverflow.ellipsis,
                        style: context.type.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (store.canSwap(index))
            IconButton(
              tooltip: tr('Another quest', 'Andere Quest'),
              color: g.dim,
              icon: const Icon(Icons.autorenew),
              onPressed: () {
                if (!store.swap(index)) {
                  snack(
                    context,
                    tr(
                      'There is no other quest left for today.',
                      'Für heute ist keine andere Quest übrig.',
                    ),
                  );
                }
              },
            )
          else
            const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _NextQuests extends StatefulWidget {
  const _NextQuests();

  @override
  State<_NextQuests> createState() => _NextQuestsState();
}

class _NextQuestsState extends State<_NextQuests> {
  late final Timer _timer = Timer.periodic(
    const Duration(seconds: 30),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = StoreScope.of(context).clock();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        tr(
          'All done. New quests in ${showDuration(midnight.difference(now))}.',
          'Alles geschafft. Neue Quests in ${showDuration(midnight.difference(now))}',
        ),
        textAlign: TextAlign.center,
        style: context.type.bodySmall,
      ),
    );
  }
}

class _WeeklyPanel extends StatelessWidget {
  const _WeeklyPanel({required this.week});
  final String week;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final done = store.game.weeklies.contains(week);
    return Panel(
      child: Row(
        children: [
          IconBadge(
            done ? Icons.check_rounded : Icons.workspace_premium_outlined,
            color: g.sun,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              Rules.weeklyChallenge(week).t,
              style: context.type.titleMedium!.copyWith(
                color: done ? g.dim : g.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (done)
            Text(tr('Done', 'Geschafft'), style: context.type.bodySmall)
          else
            FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () {
                final before = store.game.xp;
                store.finishWeekly();
                celebrate(context, gained: store.game.xp - before);
              },
              child: Text(
                '+${Rules.weeklyXp}',
                semanticsLabel: tr(
                  'Done, plus ${Rules.weeklyXp} XP',
                  'Geschafft, plus ${Rules.weeklyXp} XP',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
