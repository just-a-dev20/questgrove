import 'dart:math';
import 'dart:ui' as ui;

import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'area.dart';
import 'area_picker.dart';
import 'common.dart';

class TreeScreen extends StatefulWidget {
  const TreeScreen({super.key});

  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _TreeScreenState extends State<TreeScreen> {
  final _view = TransformationController();
  bool _list = false;
  int _fitted = -1;
  Size _port = Size.zero;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  void _fit(TreeLayout layout) {
    if (_port.isEmpty) return;
    final scale = min(
      1.0,
      _port.width / (2 * (layout.ring + (layout.count < 4 ? 300 : 120))),
    ).clamp(.25, 1.0);
    _view.value = Matrix4.identity()
      ..translateByDouble(
        _port.width / 2 - layout.centre.dx * scale,
        _port.height / 2 - layout.centre.dy * scale,
        0,
        1,
      )
      ..scaleByDouble(scale, scale, scale, 1);
  }

  void _zoom(double factor) {
    final current = _view.value.getMaxScaleOnAxis();
    final f = (current * factor).clamp(.2, 2.5) / current;
    final c = _port.center(Offset.zero);
    _view.value = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(f, f, f, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1)
      ..multiply(_view.value);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), game = store.game;
    final areas = game.activeAreas.toList();
    if (areas.isEmpty) {
      return EmptyState(
        icon: Icons.forest_outlined,
        title: tr('Your grove is empty', 'Dein Hain ist leer'),
        text: tr(
          'Plant your first area and watch it grow.',
          'Pflanze deinen ersten Bereich und sieh zu, wie er wächst.',
        ),
        action: tr('Add an area', 'Bereich hinzufügen'),
        onAction: () => open(context, const AreaPickerScreen()),
      );
    }
    final layout = TreeLayout(areas);
    return Stack(
      children: [
        if (_list)
          ListView(
            padding: pagePadding(context, bottom: 110),
            children: [
              for (final a in areas) ...[
                _AreaRow(area: a),
                const SizedBox(height: 10),
              ],
            ],
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              _port = box.biggest;
              if (_fitted != areas.length) {
                _fitted = areas.length;
                _fit(layout);
              }
              return InteractiveViewer(
                transformationController: _view,
                constrained: false,
                minScale: .2,
                maxScale: 2.5,
                boundaryMargin: const EdgeInsets.all(400),
                child: GestureDetector(
                  onTapUp: (d) {
                    final hit = layout.areaAt(d.localPosition);
                    if (hit != null) open(context, AreaScreen(hit.id));
                  },
                  child: CustomPaint(
                    size: Size.square(layout.side),
                    painter: _TreePainter(
                      layout: layout,
                      game: game,
                      name: store.name,
                      grove: context.grove,
                      type: context.type,
                      lang: lang,
                      view: _view,
                    ),
                  ),
                ),
              );
            },
          ),
        Positioned(
          right: 16,
          bottom: 16,
          child: Column(
            spacing: 10,
            children: [
              if (!_list) ...[
                _RoundButton(
                  icon: Icons.add,
                  label: tr('Zoom in', 'Vergrößern'),
                  onTap: () => _zoom(1.4),
                ),
                _RoundButton(
                  icon: Icons.remove,
                  label: tr('Zoom out', 'Verkleinern'),
                  onTap: () => _zoom(1 / 1.4),
                ),
                _RoundButton(
                  icon: Icons.center_focus_strong_outlined,
                  label: tr('Show all', 'Alles zeigen'),
                  onTap: () => _fit(layout),
                ),
              ],
              _RoundButton(
                icon: _list
                    ? Icons.forest_outlined
                    : Icons.view_agenda_outlined,
                label: _list
                    ? tr('Show as tree', 'Als Baum zeigen')
                    : tr('Show as list', 'Als Liste zeigen'),
                onTap: () => setState(() {
                  _list = !_list;
                  _fitted = -1;
                }),
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          bottom: 16,
          child: FilledButton.icon(
            key: const Key('addArea'),
            onPressed: () => open(context, const AreaPickerScreen()),
            icon: const Icon(Icons.add),
            label: Text(tr('Add area', 'Bereich')),
          ),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: label,
    style: IconButton.styleFrom(
      backgroundColor: context.grove.raised,
      foregroundColor: context.grove.ink,
      minimumSize: const Size.square(48),
    ),
    onPressed: onTap,
    icon: Icon(icon),
  );
}

class _AreaRow extends StatelessWidget {
  const _AreaRow({required this.area});
  final Area area;

  @override
  Widget build(BuildContext context) {
    final p = StoreScope.of(context).game.progress[area.id]!;
    final level = levelFor(p.xp, Rules.areaLevelCost);
    return Panel(
      onTap: () => open(context, AreaScreen(area.id)),
      child: Row(
        children: [
          IconBadge(iconFor(area.icon)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(area.name.t, style: context.type.titleMedium),
                Text(
                  tr(
                    'Level ${level.level}, ${p.skills} of ${skillCount(area)} skills',
                    'Level ${level.level}, ${p.skills} von ${skillCount(area)} Skills',
                  ),
                  style: context.type.bodySmall,
                ),
                const SizedBox(height: 8),
                Bar(level.into / level.need, height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Places the user in the centre and the areas in a circle around them.
class TreeLayout {
  TreeLayout(this.areas)
    : ring = areas.length == 1 ? 0 : max(215.0, areas.length * 56.0);

  final List<Area> areas;
  final double ring;
  static const tierStart = 92.0, tierStep = 46.0, spread = 1.25;
  static const reach = tierStart + 4 * tierStep + 60;

  int get count => areas.length;
  double get side => 2 * (ring + reach + 60);
  Offset get centre => Offset(side / 2, side / 2);

  double direction(int i) => -pi / 2 + i * 2 * pi / areas.length;

  Offset areaCentre(int i) => count == 1
      ? centre + const Offset(0, 60)
      : centre + Offset.fromDirection(direction(i), ring);

  Area? areaAt(Offset p) {
    for (var i = 0; i < count; i++) {
      final d = p - areaCentre(i);
      if (d.distance < 58) return areas[i];
      if (d.distance < reach) {
        var a = (d.direction - direction(i)) % (2 * pi);
        if (a > pi) a -= 2 * pi;
        if (a.abs() < spread / 2 + .15) return areas[i];
      }
    }
    return null;
  }
}

class _TreePainter extends CustomPainter {
  _TreePainter({
    required this.layout,
    required this.game,
    required this.name,
    required this.grove,
    required this.type,
    required this.lang,
    required this.view,
  }) : super(repaint: view);
  final TreeLayout layout;
  final GameState game;
  final String name;
  final Grove grove;
  final TextTheme type;
  final String lang;
  final TransformationController view;

  /// Labels grow when the view is zoomed out, so that they stay readable.
  double get _labels => (1 / view.value.getMaxScaleOnAxis()).clamp(1, 2.4);

  @override
  void paint(Canvas canvas, Size size) {
    final c = layout.centre;
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(
        c,
        (layout.ring + 80) * (i + 1) / 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = grove.line.withValues(alpha: .5 - i * .07),
      );
    }
    if (layout.count > 1) {
      for (var i = 0; i < layout.count; i++) {
        _root(canvas, c, layout.areaCentre(i), i);
      }
    }
    for (var i = 0; i < layout.count; i++) {
      _area(canvas, i);
    }
    if (layout.count > 1) _hub(canvas, c);
  }

  void _root(Canvas canvas, Offset from, Offset to, int i) {
    final d = to - from;
    final bend = Offset(-d.dy, d.dx) * (i.isEven ? .08 : -.08);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(
        from.dx + d.dx / 2 + bend.dx,
        from.dy + d.dy / 2 + bend.dy,
        to.dx,
        to.dy,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = grove.raised,
    );
  }

  void _hub(Canvas canvas, Offset c) {
    final level = game.level;
    canvas
      ..drawCircle(c, 50, Paint()..color = grove.ground)
      ..drawCircle(c, 42, Paint()..color = grove.raised);
    _arc(canvas, c, 46, level.into / level.need, grove.sun, 5);
    _text(
      canvas,
      '${level.level}',
      c - const Offset(0, 5),
      type.headlineMedium!.copyWith(fontSize: 30),
    );
    _text(
      canvas,
      'LEVEL',
      c + const Offset(0, 19),
      type.bodySmall!.copyWith(fontSize: 10, letterSpacing: 1),
    );
    final k = _labels;
    _text(canvas, name, c + Offset(0, 50 + 12 * k), _label(16, grove.ink));
  }

  void _area(Canvas canvas, int i) {
    final area = layout.areas[i], p = game.progress[area.id]!;
    final c = layout.areaCentre(i), dir = layout.direction(i);
    final n = area.practices.length;

    Offset at(double angle, double distance) =>
        c + Offset.fromDirection(dir + angle, distance);
    // Practices sit left and right of the trunk with the milestones.
    final slots = n + 1, trunk = n ~/ 2;
    double angleOf(int slot) => (slot / (slots - 1) - .5) * TreeLayout.spread;

    void limb(double angle, double from, double to, bool grown, double width) {
      final a = at(angle, from), b = at(angle, to);
      final side = Offset.fromDirection(dir + angle + pi / 2, angle * 9);
      final mid = (a + b) / 2 + side;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = grown ? grove.sprout : grove.line,
      );
    }

    for (var k = 0; k < n; k++) {
      final angle = angleOf(k < trunk ? k : k + 1), tier = p.tiersOf(k);
      for (var t = Rules.tierCounts.length - 1; t >= 0; t--) {
        final d = TreeLayout.tierStart + t * TreeLayout.tierStep;
        limb(
          angle,
          t == 0 ? 40 : d - TreeLayout.tierStep,
          d,
          t < tier,
          7.0 - t * 1.1,
        );
      }
      for (var t = 0; t < Rules.tierCounts.length; t++) {
        final o = at(angle, TreeLayout.tierStart + t * TreeLayout.tierStep);
        if (t < tier) {
          _leaf(canvas, o, dir + angle, grove.sprout);
        } else {
          canvas
            ..drawCircle(o, 8, Paint()..color = grove.ground)
            ..drawCircle(
              o,
              8,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5
                ..color = t == tier ? grove.dim : grove.line,
            );
          if (t == tier) {
            final low = t == 0 ? 0 : Rules.tierCounts[t - 1];
            _arc(
              canvas,
              o,
              8,
              (p.counts[k] - low) / (Rules.tierCounts[t] - low),
              grove.sprout,
              3.5,
            );
          }
        }
      }
    }

    final angle = angleOf(trunk);
    for (var m = area.milestones.length - 1; m >= 0; m--) {
      final d = TreeLayout.tierStart + 24 + m * 80.0;
      limb(angle, m == 0 ? 40 : d - 80, d, p.milestones.containsKey(m), 5);
    }
    for (var m = 0; m < area.milestones.length; m++) {
      _flower(
        canvas,
        at(angle, TreeLayout.tierStart + 24 + m * 80.0),
        reached: p.milestones.containsKey(m),
        ready: p.milestoneOpen(m),
      );
    }

    final level = levelFor(p.xp, Rules.areaLevelCost);
    canvas
      ..drawCircle(c, 46, Paint()..color = grove.ground)
      ..drawCircle(c, 38, Paint()..color = grove.surface);
    _arc(canvas, c, 42, level.into / level.need, grove.sprout, 5);
    final icon = iconFor(area.icon);
    _text(
      canvas,
      String.fromCharCode(icon.codePoint),
      c,
      TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: 32,
        color: grove.ink,
      ),
    );
    final below = layout.count == 1 || sin(dir) < .3;
    final k = _labels;
    final y = below ? 48 + 11 * k : -50 - 29 * k;
    _text(
      canvas,
      area.name.t,
      c + Offset(0, y),
      _label(16, grove.ink),
      plate: true,
    );
    _text(
      canvas,
      'Level ${level.level} · ${p.skills}/${skillCount(area)}',
      c + Offset(0, y + 19 * k),
      _label(13, grove.dim),
      plate: true,
    );
  }

  TextStyle _label(double size, Color color) =>
      type.titleMedium!.copyWith(fontSize: size * _labels, color: color);

  void _leaf(Canvas canvas, Offset o, double direction, Color color) {
    canvas
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(direction + pi / 2)
      ..drawPath(
        Path()
          ..moveTo(0, -16)
          ..cubicTo(13, -7, 11, 8, 0, 12)
          ..cubicTo(-11, 8, -13, -7, 0, -16),
        Paint()..color = color,
      )
      ..drawLine(
        const Offset(0, 8),
        const Offset(0, -9),
        Paint()
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = grove.onSprout.withValues(alpha: .55),
      )
      ..restore();
  }

  void _flower(
    Canvas canvas,
    Offset o, {
    required bool reached,
    required bool ready,
  }) {
    final paint = Paint()
      ..color = reached
          ? grove.blossom
          : ready
          ? grove.blossom.withValues(alpha: .8)
          : grove.line
      ..style = reached ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(o, 15, Paint()..color = grove.ground);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        o + Offset.fromDirection(-pi / 2 + i * 2 * pi / 5, 9),
        reached ? 7.5 : 5.5,
        paint,
      );
    }
    canvas.drawCircle(
      o,
      4.5,
      Paint()..color = reached ? grove.sun : grove.raised,
    );
  }

  void _arc(
    Canvas canvas,
    Offset c,
    double r,
    double value,
    Color color,
    double width,
  ) {
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = grove.raised,
      )
      ..drawArc(
        Rect.fromCircle(center: c, radius: r),
        -pi / 2,
        2 * pi * value.clamp(0, 1),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = value > 0 ? color : Colors.transparent,
      );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset centre,
    TextStyle style, {
    bool plate = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: min(190 * _labels, 330));
    final o = centre - Offset(painter.width / 2, painter.height / 2);
    if (plate) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (o & painter.size).inflate(3),
          const Radius.circular(6),
        ),
        Paint()
          ..color = grove.ground.withValues(alpha: .82)
          ..maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    painter
      ..paint(canvas, o)
      ..dispose();
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      old.game != game ||
      old.grove != grove ||
      old.lang != lang ||
      old.name != name;
}
