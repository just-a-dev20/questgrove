import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

/// Colours of the grove: night forest and daylight meadow.
class Grove extends ThemeExtension<Grove> {
  const Grove({
    required this.ground,
    required this.surface,
    required this.raised,
    required this.line,
    required this.ink,
    required this.dim,
    required this.sprout,
    required this.onSprout,
    required this.blossom,
    required this.sun,
  });

  final Color ground, surface, raised, line, ink, dim;

  /// Progress and main actions.
  final Color sprout, onSprout;

  /// Milestones.
  final Color blossom;

  /// XP, luck and rewards.
  final Color sun;

  static const night = Grove(
    ground: Color(0xFF0D1411),
    surface: Color(0xFF15201A),
    raised: Color(0xFF1F2D25),
    line: Color(0xFF2B3B32),
    ink: Color(0xFFF0F4E9),
    dim: Color(0xFF9AAEA1),
    sprout: Color(0xFFB7E261),
    onSprout: Color(0xFF15210A),
    blossom: Color(0xFFFF9F85),
    sun: Color(0xFFF6C756),
  );

  static const day = Grove(
    ground: Color(0xFFF3F3E8),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFE6E9D8),
    line: Color(0xFFD5DAC6),
    ink: Color(0xFF17231B),
    dim: Color(0xFF56665B),
    sprout: Color(0xFF3F7A1B),
    onSprout: Color(0xFFFFFFFF),
    blossom: Color(0xFFC04A2E),
    sun: Color(0xFF946200),
  );

  @override
  Grove copyWith() => this;

  @override
  Grove lerp(Grove? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return Grove(
      ground: c(ground, other.ground),
      surface: c(surface, other.surface),
      raised: c(raised, other.raised),
      line: c(line, other.line),
      ink: c(ink, other.ink),
      dim: c(dim, other.dim),
      sprout: c(sprout, other.sprout),
      onSprout: c(onSprout, other.onSprout),
      blossom: c(blossom, other.blossom),
      sun: c(sun, other.sun),
    );
  }
}

extension GroveContext on BuildContext {
  Grove get grove => Theme.of(this).extension<Grove>()!;
  TextTheme get type => Theme.of(this).textTheme;
}

const displayFont = 'Bricolage';

ThemeData groveTheme(Brightness brightness) {
  final g = brightness == Brightness.dark ? Grove.night : Grove.day;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: g.sprout,
        brightness: brightness,
      ).copyWith(
        primary: g.sprout,
        onPrimary: g.onSprout,
        secondary: g.sun,
        tertiary: g.blossom,
        surface: g.ground,
        onSurface: g.ink,
        onSurfaceVariant: g.dim,
        outline: g.line,
        outlineVariant: g.line,
        surfaceContainerLowest: g.ground,
        surfaceContainerLow: g.surface,
        surfaceContainer: g.surface,
        surfaceContainerHigh: g.surface,
        surfaceContainerHighest: g.raised,
        secondaryContainer: g.raised,
        onSecondaryContainer: g.ink,
      );
  final base = ThemeData(colorScheme: scheme, brightness: brightness);
  TextStyle display(TextStyle? s, double size, [double height = 1.1]) =>
      s!.copyWith(
        fontFamily: displayFont,
        fontSize: size,
        height: height,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
        letterSpacing: -.3,
        color: g.ink,
      );
  final text = base.textTheme;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return base.copyWith(
    scaffoldBackgroundColor: g.ground,
    extensions: [g],
    textTheme: text.copyWith(
      displayLarge: display(text.displayLarge, 96, 1),
      displaySmall: display(text.displaySmall, 34),
      headlineMedium: display(text.headlineMedium, 27),
      titleLarge: display(text.titleLarge, 20, 1.2),
      titleMedium: text.titleMedium!.copyWith(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: g.ink,
      ),
      bodyLarge: text.bodyLarge!.copyWith(fontSize: 16, height: 1.45),
      bodyMedium: text.bodyMedium!.copyWith(fontSize: 14, height: 1.4),
      bodySmall: text.bodySmall!.copyWith(
        fontSize: 13,
        height: 1.35,
        color: g.dim,
      ),
      labelLarge: text.labelLarge!.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: g.ground,
      foregroundColor: g.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: display(text.titleLarge, 20),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: g.ink,
        side: BorderSide(color: g.line),
        shape: shape,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: g.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: g.sprout,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? g.onSprout : g.dim,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? g.ink : g.dim,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: g.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: g.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: g.line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: g.ink,
      contentTextStyle: text.bodyMedium!.copyWith(
        color: g.ground,
        fontSize: 14,
        height: 1.35,
      ),
      actionTextColor: brightness == Brightness.dark
          ? Grove.day.sprout
          : Grove.night.sprout,
      shape: shape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: g.surface,
      titleTextStyle: display(text.titleLarge, 21),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: g.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dividerTheme: DividerThemeData(color: g.line, space: 1),
  );
}

const tierColors = [
  Color(0xFFC98A5A),
  Color(0xFFB9C4C9),
  Color(0xFFE8B93C),
  Color(0xFF6CC9B4),
  Color(0xFF8FB4FF),
];

IconData iconFor(String key) => _icons[key] ?? Icons.spa_outlined;

/// True when every icon key of the catalog and the achievements can be drawn.
bool get iconsComplete => {
  ...areaIcons,
  ...achievements.map((a) => a.icon),
}.every(_icons.containsKey);

const _icons = <String, IconData>{
  'dumbbell': Icons.fitness_center,
  'run': Icons.directions_run,
  'walk': Icons.directions_walk,
  'bike': Icons.directions_bike,
  'pool': Icons.pool,
  'yoga': Icons.self_improvement,
  'stretch': Icons.accessibility_new,
  'mountain': Icons.landscape_outlined,
  'martial': Icons.sports_martial_arts,
  'music': Icons.music_note_outlined,
  'gym': Icons.sports_gymnastics,
  'hike': Icons.hiking,
  'sleep': Icons.bedtime_outlined,
  'water': Icons.water_drop_outlined,
  'food': Icons.restaurant,
  'cookie': Icons.cookie_outlined,
  'smokefree': Icons.smoke_free,
  'nodrink': Icons.no_drinks_outlined,
  'scale': Icons.monitor_weight_outlined,
  'spa': Icons.spa_outlined,
  'heart': Icons.favorite_border,
  'posture': Icons.airline_seat_recline_normal,
  'medical': Icons.medical_services_outlined,
  'air': Icons.air,
  'face': Icons.face_outlined,
  'shield': Icons.shield_outlined,
  'journal': Icons.edit_note,
  'target': Icons.adjust,
  'star': Icons.star_border_rounded,
  'check': Icons.task_alt,
  'sunrise': Icons.wb_twilight,
  'night': Icons.nights_stay_outlined,
  'phone': Icons.phonelink_erase,
  'candle': Icons.local_fire_department_outlined,
  'book': Icons.menu_book,
  'calculate': Icons.calculate_outlined,
  'history': Icons.account_balance_outlined,
  'science': Icons.science_outlined,
  'brain': Icons.psychology_outlined,
  'school': Icons.school_outlined,
  'chess': Icons.grid_on,
  'code': Icons.code,
  'money': Icons.savings_outlined,
  'chart': Icons.show_chart,
  'work': Icons.work_outline,
  'search': Icons.search,
  'store': Icons.storefront_outlined,
  'mic': Icons.mic_none,
  'people': Icons.people_outline,
  'pen': Icons.draw_outlined,
  'paint': Icons.brush_outlined,
  'camera': Icons.photo_camera_outlined,
  'video': Icons.videocam_outlined,
  'tools': Icons.handyman_outlined,
  'palette': Icons.palette_outlined,
  'cake': Icons.cake_outlined,
  'clean': Icons.cleaning_services_outlined,
  'box': Icons.inventory_2_outlined,
  'plant': Icons.local_florist_outlined,
  'eco': Icons.eco_outlined,
  'pet': Icons.pets,
  'home': Icons.home_outlined,
  'child': Icons.child_care,
  'ear': Icons.hearing,
  'favorite': Icons.favorite_outline,
  'volunteer': Icons.volunteer_activism_outlined,
  'clothes': Icons.checkroom,
  'travel': Icons.flight_takeoff,
  'park': Icons.park_outlined,
  'space': Icons.auto_awesome_outlined,
  'language': Icons.translate,
  'ball': Icons.sports_volleyball_outlined,
  'fire': Icons.local_fire_department_outlined,
  'flag': Icons.flag_outlined,
  'chest': Icons.redeem,
  'crown': Icons.workspace_premium_outlined,
  'tree': Icons.forest_outlined,
  'trophy': Icons.emoji_events_outlined,
  'lucky': Icons.casino_outlined,
  'up': Icons.trending_up,
};
