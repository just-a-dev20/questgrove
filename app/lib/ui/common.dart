import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';

/// Gives every screen the store and rebuilds it on changes.
class StoreScope extends InheritedNotifier<GroveStore> {
  const StoreScope({super.key, required GroveStore store, required super.child})
    : super(notifier: store);

  static GroveStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  static GroveStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.border,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;
  final Color? border;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.grove.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: border ?? context.grove.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// The main button of a page. It stays above the keyboard.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: child,
    ),
  );
}

/// Text next to it says the same, so screen readers skip it.
class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.color, this.height = 8});
  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder(
        tween: Tween(end: value.clamp(0, 1).toDouble()),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: height,
          color: color ?? context.grove.sprout,
          backgroundColor: context.grove.raised,
        ),
      ),
    ),
  );
}

class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 44});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.grove.sprout;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(size * .34),
      ),
      child: Icon(icon, color: c, size: size * .52),
    );
  }
}

/// The sign of the app: a sprout with one blossom.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _BrandPainter(context.grove.sprout, context.grove.blossom),
  );
}

class _BrandPainter extends CustomPainter {
  _BrandPainter(this.leaf, this.blossom);
  final Color leaf, blossom;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final fill = Paint()..color = leaf;
    canvas
      ..drawPath(
        Path()
          ..moveTo(50, 94)
          ..quadraticBezierTo(47, 62, 55, 34),
        Paint()
          ..color = leaf
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 9,
      )
      ..drawPath(
        Path()
          ..moveTo(50, 68)
          ..cubicTo(40, 38, 22, 32, 6, 34)
          ..cubicTo(10, 56, 26, 70, 50, 68),
        fill,
      )
      ..drawPath(
        Path()
          ..moveTo(52, 58)
          ..cubicTo(60, 40, 76, 34, 94, 40)
          ..cubicTo(88, 58, 72, 66, 52, 58),
        fill,
      )
      ..drawCircle(const Offset(56, 19), 13, Paint()..color = blossom);
  }

  @override
  bool shouldRepaint(_BrandPainter old) =>
      old.leaf != leaf || old.blossom != blossom;
}

/// One to five leaves, one for each league.
class LeagueCrest extends StatelessWidget {
  const LeagueCrest(this.tier, {super.key, this.size = 48});
  final int tier;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _CrestPainter(tier));
}

class _CrestPainter extends CustomPainter {
  _CrestPainter(this.tier);
  final int tier;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 100)
      ..translate(50, 88);
    final color = tierColors[tier], count = tier + 1;
    for (var i = 0; i < count; i++) {
      final angle = count == 1 ? 0.0 : (i / (count - 1) - .5) * 2.3;
      final middle = 1 - (angle.abs() / 2.3) * .5;
      canvas
        ..save()
        ..rotate(angle);
      final h = 82 * middle;
      canvas
        ..drawPath(
          Path()
            ..cubicTo(-34, -h * .3, -24, -h * .78, 0, -h)
            ..cubicTo(24, -h * .78, 34, -h * .3, 0, 0),
          Paint()..color = Color.lerp(color, Colors.black, i.isOdd ? .18 : 0)!,
        )
        ..drawLine(
          Offset(0, -h * .1),
          Offset(0, -h * .7),
          Paint()
            ..color = Colors.black.withValues(alpha: .25)
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_CrestPainter old) => old.tier != tier;
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(icon, size: 72),
          const SizedBox(height: 20),
          Text(
            title,
            style: context.type.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: context.type.bodyLarge!.copyWith(color: context.grove.dim),
          ),
          if (action != null) ...[
            const SizedBox(height: 24),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}

/// Keeps content readable on tablets.
EdgeInsets pagePadding(BuildContext context, {double bottom = 32}) {
  final side = max(20.0, (MediaQuery.sizeOf(context).width - 620) / 2);
  return EdgeInsets.fromLTRB(side, 8, side, bottom);
}

/// Asks for a time and for the permission. Null when either is missing.
Future<int?> pickReminder(BuildContext context, int start) async {
  final phone = StoreScope.read(context).phone;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
  );
  if (time == null) return null;
  if (await phone.askForNotifications()) return time.hour * 60 + time.minute;
  if (context.mounted) {
    snack(
      context,
      tr(
        'Notifications are blocked. Allow them in the settings of your phone.',
        'Mitteilungen sind blockiert. Erlaube sie in den Einstellungen deines Handys.',
      ),
    );
  }
  return null;
}

void snack(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        persist: false,
        duration: const Duration(seconds: 4),
      ),
    );
}

/// Runs [job] and shows a readable message when the server refuses.
Future<bool> guarded(BuildContext context, Future<void> Function() job) async {
  try {
    await job();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) snack(context, errorText(e.code));
    return false;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> open<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
