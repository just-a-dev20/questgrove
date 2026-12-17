import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'account.dart';
import 'common.dart';

class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});

  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final store = StoreScope.read(context);
    if (store.signedIn) await guarded(context, store.loadLeague);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    if (!store.signedIn) return const NeedsAccount();
    final league = store.league;
    if (league == null) {
      return store.syncError == null
          ? const Center(child: CircularProgressIndicator())
          : EmptyState(
              icon: Icons.cloud_off_outlined,
              title: tr('No connection', 'Keine Verbindung'),
              text: errorText(store.syncError!),
              action: tr('Try again', 'Erneut versuchen'),
              onAction: _load,
            );
    }
    final members = (league['members'] as List).cast<Map<String, dynamic>>();
    final tier = league['tier'] as int, zone = league['zone'] as int;
    final end = DateTime.fromMillisecondsSinceEpoch(league['endsAt'] as int);
    final results = store.game.leagueResults;
    final place = members.indexWhere((m) => m['you'] == true);
    final bots = members.any((m) => m['bot'] == true);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: pagePadding(context),
        children: [
          Row(
            children: [
              LeagueCrest(tier, size: 76),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      leagueTiers[tier].t,
                      style: context.type.headlineMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        'Ends in ${showDuration(end.difference(store.clock()))}',
                        'Endet in ${showDuration(end.difference(store.clock()))}',
                      ),
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
              if (results.isNotEmpty)
                IconButton(
                  tooltip: tr('Past weeks', 'Vergangene Wochen'),
                  onPressed: () => _history(context, results),
                  icon: const Icon(Icons.history),
                ),
            ],
          ),
          if (results.lastOrNull case final last?
              when last.week == weekOfDay(addDays(store.today, -7))) ...[
            const SizedBox(height: 16),
            _ResultBanner(last),
          ],
          const SizedBox(height: 16),
          Text(
            place < zone && tier < 4
                ? tr(
                    'You are in the zone that moves up to the ${leagueTiers[tier + 1].t}.',
                    'Du bist in der Zone für den Aufstieg in die ${leagueTiers[tier + 1].t}.',
                  )
                : place >= members.length - zone && tier > 0
                ? tr(
                    'You are in the zone that moves down. A quest helps.',
                    'Du bist in der Abstiegszone. Eine Quest hilft.',
                  )
                : tr(
                    'Every XP of this week counts.',
                    'Alle XP dieser Woche zählen.',
                  ),
            style: context.type.bodyLarge,
          ),
          const SizedBox(height: 14),
          for (final (i, m) in members.indexed) ...[
            if (i == zone && tier < 4 && zone > 0)
              _Divider(
                Icons.arrow_upward,
                tr('moves up', 'steigt auf'),
                g.sprout,
              ),
            if (i == members.length - zone && tier > 0 && zone > 0)
              _Divider(
                Icons.arrow_downward,
                tr('moves down', 'steigt ab'),
                g.blossom,
              ),
            _Member(place: i + 1, member: m),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          Text(
            [
              if (bots)
                tr(
                  'Players marked as bots are run by the server until enough people take part.',
                  'Als Bot markierte Mitspieler steuert der Server, bis genug Menschen mitmachen.',
                ),
              tr(
                'Press and hold a name to report it.',
                'Halte einen Namen gedrückt, um ihn zu melden.',
              ),
            ].join(' '),
            style: context.type.bodySmall,
          ),
        ],
      ),
    );
  }

  void _history(BuildContext context, List<LeagueResult> results) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Text(
              tr('Past weeks', 'Vergangene Wochen'),
              style: context.type.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final r in results.reversed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: LeagueCrest(r.tier, size: 36),
                title: Text(leagueTiers[r.tier].t),
                subtitle: Text(showDay(mondayOfWeek(r.week))),
                trailing: Text(
                  tr('Place ${r.rank}', 'Platz ${r.rank}'),
                  style: context.type.titleMedium,
                ),
              ),
          ],
        ),
      );
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner(this.result);
  final LeagueResult result;

  @override
  Widget build(BuildContext context) {
    final g = context.grove, r = result;
    final up = r.newTier > r.tier, down = r.newTier < r.tier;
    return Panel(
      color: (up ? g.sprout : g.raised).withValues(alpha: up ? .16 : 1),
      border: up ? g.sprout : g.line,
      child: Row(
        children: [
          Icon(
            up
                ? Icons.arrow_upward
                : down
                ? Icons.arrow_downward
                : Icons.remove,
            color: up ? g.sprout : g.dim,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  up
                      ? tr(
                          'Moved up to the ${leagueTiers[r.newTier].t}',
                          'Aufgestiegen in die ${leagueTiers[r.newTier].t}',
                        )
                      : down
                      ? tr(
                          'Moved down to the ${leagueTiers[r.newTier].t}',
                          'Abgestiegen in die ${leagueTiers[r.newTier].t}',
                        )
                      : tr('League kept', 'Liga gehalten'),
                  style: context.type.titleMedium,
                ),
                Text(
                  tr(
                    'Last week: place ${r.rank} of ${r.size}',
                    'Letzte Woche: Platz ${r.rank} von ${r.size}',
                  ),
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

class _Divider extends StatelessWidget {
  const _Divider(this.icon, this.text, this.color);
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 12),
    child: Row(
      spacing: 8,
      children: [
        Expanded(child: Divider(color: color.withValues(alpha: .4))),
        Icon(icon, size: 16, color: color),
        Text(text, style: context.type.bodySmall!.copyWith(color: color)),
        Expanded(child: Divider(color: color.withValues(alpha: .4))),
      ],
    ),
  );
}

class _Member extends StatelessWidget {
  const _Member({required this.place, required this.member});
  final int place;
  final Map<String, dynamic> member;

  @override
  Widget build(BuildContext context) {
    final g = context.grove;
    final you = member['you'] == true, bot = member['bot'] == true;
    final name = member['name'] as String? ?? tr('Anonymous', 'Anonym');
    return GestureDetector(
      onLongPress: you || bot || member['name'] == null
          ? null
          : () async {
              final store = StoreScope.read(context);
              if (await confirm(
                    context,
                    title: tr('Report this name?', 'Diesen Namen melden?'),
                    text: tr(
                      '"$name" is hidden after several reports.',
                      '„$name“ wird nach mehreren Meldungen ausgeblendet.',
                    ),
                    action: tr('Report', 'Melden'),
                  ) &&
                  context.mounted &&
                  await guarded(
                    context,
                    () => store.api.call('POST', 'league/report', {
                      'id': member['id'],
                    }),
                  ) &&
                  context.mounted) {
                snack(context, tr('Reported. Thank you.', 'Gemeldet. Danke.'));
              }
            },
      child: Panel(
        color: you ? g.sprout.withValues(alpha: .12) : null,
        border: you ? g.sprout : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '$place',
                style: context.type.titleMedium!.copyWith(
                  color: you ? g.ink : g.dim,
                ),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.titleMedium,
                    ),
                  ),
                  if (bot || you)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: g.raised,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        you ? tr('you', 'du') : 'Bot',
                        style: context.type.bodySmall!.copyWith(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '${member['points']} XP',
              style: context.type.labelLarge!.copyWith(color: g.dim),
            ),
          ],
        ),
      ),
    );
  }
}
