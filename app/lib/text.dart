import 'package:grove_core/grove_core.dart';

/// Language of the interface: `en` or `de`. Set by the store.
String lang = 'en';

String tr(String en, String de) => lang == 'de' ? de : en;

extension LocText on Loc {
  String get t => of(lang);
}

String showDay(String day) => lang == 'de'
    ? '${day.substring(8)}.${day.substring(5, 7)}.${day.substring(0, 4)}'
    : day;

String showMinutes(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

String showDuration(Duration d) {
  if (d.isNegative) return tr('a moment', 'Kürze');
  if (d.inDays > 0) {
    return tr(
      '${d.inDays} d ${d.inHours % 24} h',
      '${d.inDays} T ${d.inHours % 24} Std.',
    );
  }
  if (d.inHours > 0) {
    return tr(
      '${d.inHours} h ${d.inMinutes % 60} min',
      '${d.inHours} Std. ${d.inMinutes % 60} Min.',
    );
  }
  return tr('${d.inMinutes + 1} min', '${d.inMinutes + 1} Min.');
}

String effortName(Effort e) => switch (e) {
  Effort.easy => tr('easy', 'leicht'),
  Effort.medium => tr('medium', 'mittel'),
  Effort.hard => tr('hard', 'schwer'),
};

String paceName(Pace p) => switch (p) {
  Pace.gentle => tr('Gentle', 'Sanft'),
  Pace.steady => tr('Steady', 'Stetig'),
  Pace.bold => tr('Bold', 'Mutig'),
};

String paceText(Pace p) => switch (p) {
  Pace.gentle => tr(
    'Mostly easy quests. Good for a full life.',
    'Vor allem leichte Quests. Gut für volle Tage.',
  ),
  Pace.steady => tr(
    'One easy and two medium quests a day.',
    'Eine leichte und zwei mittlere Quests am Tag.',
  ),
  Pace.bold => tr(
    'Two medium and one hard quest a day.',
    'Zwei mittlere und eine schwere Quest am Tag.',
  ),
};

/// Message for an error code of the server.
String errorText(String code) => switch (code) {
  'offline' => tr(
    'The server cannot be reached. Your progress is safe on this device.',
    'Der Server ist nicht erreichbar. Dein Fortschritt ist auf diesem Gerät sicher.',
  ),
  'no_server' => tr('No server is set up.', 'Es ist kein Server eingerichtet.'),
  'not_questgrove' => tr(
    'There is no Questgrove server at this address.',
    'Unter dieser Adresse läuft kein Questgrove-Server.',
  ),
  'invalid_address' => tr(
    'Enter an address with https://. Plain http:// works only in your own network.',
    'Gib eine Adresse mit https:// ein. http:// geht nur im eigenen Netzwerk.',
  ),
  'invalid_email' => tr(
    'Check the email address.',
    'Prüfe die E-Mail-Adresse.',
  ),
  'invalid_password' => tr(
    'The password needs 8 to 128 characters.',
    'Das Passwort braucht 8 bis 128 Zeichen.',
  ),
  'email_taken' => tr(
    'There is already an account with this email address.',
    'Zu dieser E-Mail-Adresse gibt es schon ein Konto.',
  ),
  'wrong_login' => tr(
    'Email address or password is wrong.',
    'E-Mail-Adresse oder Passwort ist falsch.',
  ),
  'wrong_password' => tr('The password is wrong.', 'Das Passwort ist falsch.'),
  'wrong_code' => tr(
    'The code is wrong or has expired.',
    'Der Code ist falsch oder abgelaufen.',
  ),
  'too_many' => tr(
    'Too many attempts. Try again in a few minutes.',
    'Zu viele Versuche. Probier es in ein paar Minuten noch einmal.',
  ),
  'signup_closed' => tr(
    'This server does not accept new accounts.',
    'Dieser Server nimmt keine neuen Konten an.',
  ),
  'signed_out' => tr('Sign in again.', 'Melde dich erneut an.'),
  'mail_disabled' => tr(
    'This server cannot send emails. Ask the person who runs it.',
    'Dieser Server kann keine E-Mails senden. Frag, wer ihn betreibt.',
  ),
  'sensitive_consent' => tr(
    'Sync is paused: your grove contains a sensitive area. Allow it in the settings.',
    'Sync pausiert: Dein Hain enthält einen sensiblen Bereich. Erlaube es in den Einstellungen.',
  ),
  'rejected' => tr(
    'The server did not take some entries. Check the date of this device.',
    'Der Server hat einige Einträge nicht angenommen. Prüfe das Datum dieses Geräts.',
  ),
  'ai_disabled' => tr(
    'The AI is not set up on this server.',
    'Auf diesem Server ist die KI nicht eingerichtet.',
  ),
  'ai_limit_user' => tr(
    'You have used all AI requests for today.',
    'Du hast alle KI-Anfragen für heute verbraucht.',
  ),
  'ai_limit_total' => tr(
    'This server has used all AI requests for today.',
    'Dieser Server hat alle KI-Anfragen für heute verbraucht.',
  ),
  'ai_key_invalid' || 'ai_no_credit' => tr(
    'The AI access of this server does not work. Tell the person who runs it.',
    'Der KI-Zugang dieses Servers funktioniert nicht. Sag Bescheid, wer ihn betreibt.',
  ),
  'ai_busy' || 'ai_unreachable' || 'ai_bad_answer' => tr(
    'The AI did not answer. Try again.',
    'Die KI hat nicht geantwortet. Probier es noch einmal.',
  ),
  _ => tr(
    'Something went wrong. Try again.',
    'Etwas ist schiefgelaufen. Probier es noch einmal.',
  ),
};
