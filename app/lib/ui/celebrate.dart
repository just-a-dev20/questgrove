import 'dart:math';

import 'package:flutter/services.dart';
import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../text.dart';
import '../theme.dart';
import 'common.dart';

const tierNames = ['I', 'II', 'III', 'IV', 'V'];

/// Does a practice and shows what it brought.
void practise(BuildContext context, PracticeRef ref) {
  final store = StoreScope.read(context);
  final before = store.game.xp;
  store.practise(ref);
  HapticFeedback.mediumImpact();
  celebrate(context, gained: store.game.xp - before, undo: ref);
}

/// Shows everything that the last action unlocked.
Future<void> celebrate(
  BuildContext context, {
  int gained = 0,
  PracticeRef? undo,
}) async {
  final store = StoreScope.read(context);
  final news = store.celebrations.toList();
  store.celebrations.clear();
  final skills = news.whereType<NewSkill>();
  final parts = [
    if (gained > 0) '+$gained XP',
    for (final s in skills)
      tr(
        'New skill in ${s.area.name.t}: stage ${tierNames[s.tier]}',
        'Neuer Skill in ${s.area.name.t}: Stufe ${tierNames[s.tier]}',
      ),
  ];
  if (parts.isNotEmpty) {
    snack(
      context,
      parts.join(' · '),
      action: undo == null
          ? null
          : SnackBarAction(
              label: tr('Undo', 'Rückgängig'),
              onPressed: () => store.undo(undo),
            ),
    );
  }
  final levels = news.whereType<LevelUp>();
  final unlocked = [
    for (final a in news.whereType<NewAchievement>()) a.achievement,
  ];
  if (levels.isEmpty && unlocked.isEmpty) return;
  await _fullScreen(
    context,
    _LevelPage(level: levels.lastOrNull?.level, unlocked: unlocked),
  );
}

Future<void> revealChest(BuildContext context) async {
  final store = StoreScope.read(context);
  final reward = store.openChest();
  HapticFeedback.heavyImpact();
  await _fullScreen(context, _ChestPage(reward));
  if (context.mounted) await celebrate(context);
}

Future<void> _fullScreen(BuildContext context, Widget page) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: context.grove.ground,
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

class _LevelPage extends StatelessWidget {
  const _LevelPage({required this.level, required this.unlocked});
  final int? level;
  final List<Achievement> unlocked;

  @override
  Widget build(BuildContext context) {
    final g = context.grove, store = StoreScope.of(context);
    final level = this.level;
    final info = store.game.level;
    return _Stage(
      colour: level == null ? g.blossom : g.sprout,
      share: level == null
          ? tr(
              'I unlocked "${unlocked.first.name.t}" in Questgrove.',
              'Ich habe in Questgrove „${unlocked.first.name.t}“ freigeschaltet.',
            )
          : tr(
              'I reached level $level in Questgrove: ${rankFor(level).t}.',
              'Ich habe in Questgrove Level $level erreicht: ${rankFor(level).t}.',
            ),
      centre: level == null
          ? Icon(iconFor(unlocked.first.icon), size: 88, color: g.blossom)
          : Text('$level', style: context.type.displayLarge),
      children: [
        Text(
          level == null
              ? tr('Achievement unlocked', 'Erfolg freigeschaltet')
              : isNewRankAt(level)
              ? tr(
                  'New rank: ${rankFor(level).t}',
                  'Neuer Rang: ${rankFor(level).t}',
                )
              : tr('Level up', 'Level aufgestiegen'),
          style: context.type.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        if (level != null) ...[
          Bar(info.into / info.need),
          const SizedBox(height: 8),
          Text(
            tr(
              '${info.need - info.into} XP to level ${info.level + 1}',
              'Noch ${info.need - info.into} XP bis Level ${info.level + 1}',
            ),
            style: context.type.bodySmall,
          ),
        ],
        for (final a in unlocked) ...[
          const SizedBox(height: 12),
          Panel(
            child: Row(
              children: [
                IconBadge(iconFor(a.icon), color: g.blossom),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.name.t, style: context.type.titleMedium),
                      Text(a.text.t, style: context.type.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ChestPage extends StatelessWidget {
  const _ChestPage(this.reward);
  final ChestReward reward;

  @override
  Widget build(BuildContext context) {
    final g = context.grove;
    final (icon, title, text) = switch (reward.kind) {
      ChestKind.jackpot => (
        Icons.workspace_premium,
        'Jackpot: +${reward.xp} XP',
        tr(
          'The rarest find. Only 3 in 100 chests hold it.',
          'Der seltenste Fund. Nur 3 von 100 Truhen enthalten ihn.',
        ),
      ),
      ChestKind.xp => (
        Icons.bolt,
        '+${reward.xp} XP',
        tr('Straight to your level.', 'Direkt auf dein Level.'),
      ),
      ChestKind.boost => (
        Icons.rocket_launch_outlined,
        tr('XP boost', 'XP-Boost'),
        tr(
          'Your next ${Rules.boostQuests} quests bring double XP.',
          'Deine nächsten ${Rules.boostQuests} Quests bringen doppelte XP.',
        ),
      ),
      ChestKind.shield => (
        Icons.shield_outlined,
        tr('Streak shield', 'Serienschutz'),
        tr(
          'It covers one missed day. You can hold ${Rules.maxShields}.',
          'Er fängt einen verpassten Tag ab. Du kannst ${Rules.maxShields} sammeln.',
        ),
      ),
    };
    return _Stage(
      colour: g.sun,
      share: reward.kind == ChestKind.jackpot
          ? tr(
              'I found the jackpot in Questgrove!',
              'Ich habe in Questgrove den Jackpot gefunden!',
            )
          : null,
      centre: Icon(icon, size: 88, color: g.sun),
      children: [
        Text(
          title,
          style: context.type.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          text,
          style: context.type.bodyLarge!.copyWith(color: g.dim),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Growth rings that spread from the centre, like a cut tree trunk.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.colour,
    required this.centre,
    required this.children,
    this.share,
  });
  final Color colour;
  final Widget centre;
  final List<Widget> children;
  final String? share;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    // No Scaffold here: it would show the snack bar on top of the buttons.
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            TweenAnimationBuilder(
                              tween: Tween(begin: still ? 1.0 : .0, end: 1.0),
                              duration: const Duration(milliseconds: 1100),
                              curve: Curves.easeOutCubic,
                              builder: (context, t, child) => CustomPaint(
                                painter: _RingPainter(colour, t),
                                child: SizedBox.square(
                                  dimension: 290,
                                  child: Center(
                                    child: Transform.scale(
                                      scale: .6 + .4 * t,
                                      child: child,
                                    ),
                                  ),
                                ),
                              ),
                              child: centre,
                            ),
                            const SizedBox(height: 20),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (share case final text?) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                StoreScope.read(context).phone.share(text),
                            icon: const Icon(Icons.ios_share, size: 20),
                            label: Text(tr('Share', 'Teilen')),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(tr('Continue', 'Weiter')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.colour, this.t);
  final Color colour;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var ring = 0; ring < 6; ring++) {
      final own = ((t * 1.6) - ring * .12).clamp(0, 1).toDouble();
      if (own == 0) continue;
      final radius = (70 + ring * 14.5) * (.7 + .3 * own);
      final path = Path();
      for (var i = 0; i <= 72; i++) {
        final a = i / 72 * 2 * pi;
        final r =
            radius + sin(a * 3 + ring * .7) * 2.6 + sin(a * 7 + ring) * 1.1;
        final p = c + Offset(cos(a) * r, sin(a) * r);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring.isEven ? 3 : 1.5
          ..color = colour.withValues(alpha: own * (1 - ring * .14)),
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.colour != colour;
}
