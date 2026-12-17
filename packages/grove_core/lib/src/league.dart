import 'catalog.dart';
import 'days.dart';

const leagueTiers = [
  Loc('Bronze League', 'Bronze-Liga'),
  Loc('Silver League', 'Silber-Liga'),
  Loc('Gold League', 'Gold-Liga'),
  Loc('Platinum League', 'Platin-Liga'),
  Loc('Diamond League', 'Diamant-Liga'),
];

const leagueGroupSize = 30;

/// How many places at each end of a group of [size] move up or down.
int leagueZone(int size) => size < 3 ? 0 : (size ~/ 3).clamp(1, 5);

/// A league week closes on Monday at 12:00 UTC. By then Sunday is over in
/// every time zone, so nobody loses points from Sunday evening.
const leagueGrace = Duration(hours: 12);

String leagueWeekAt(DateTime now) =>
    weekOfDay(dayOf(now.toUtc().subtract(leagueGrace)));

DateTime leagueWeekEnd(String week) =>
    parseDay(mondayOfWeek(week)).add(const Duration(days: 7) + leagueGrace);
