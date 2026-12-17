import 'package:grove_core/grove_core.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../text.dart';
import '../theme.dart';
import 'account.dart';
import 'common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings', 'Einstellungen'))),
      body: ListView(
        padding: pagePadding(context),
        children: [
          _Group(tr('You', 'Du'), [
            ListTile(
              title: Text(tr('Name', 'Name')),
              trailing: Text(store.name, style: context.type.bodyLarge),
              onTap: () async {
                final name = await askText(
                  context,
                  title: tr('Your name', 'Dein Name'),
                  initial: store.name,
                  maxLength: 30,
                );
                if (name != null && name.isNotEmpty) {
                  store.updateProfile(name: name);
                }
              },
            ),
            _Choice<Pace>(
              title: tr('Pace', 'Tempo'),
              value: store.pace,
              options: {for (final p in Pace.values) p: paceName(p)},
              onChanged: (p) {
                store.updateProfile(pace: p);
                snack(
                  context,
                  tr('From tomorrow: ', 'Ab morgen: ') + paceText(p),
                );
              },
            ),
            ListTile(
              title: Text(tr('Reminder', 'Erinnerung')),
              trailing: Text(
                store.reminder == null
                    ? tr('Off', 'Aus')
                    : showMinutes(store.reminder!),
                style: context.type.bodyLarge,
              ),
              onTap: () async {
                final time = await pickReminder(
                  context,
                  store.reminder ?? 18 * 60,
                );
                if (time != null) store.setReminder(time);
              },
              onLongPress: store.reminder == null
                  ? null
                  : () => store.setReminder(null),
            ),
            if (store.reminder != null)
              ListTile(
                title: Text(
                  tr('Turn off the reminder', 'Erinnerung ausschalten'),
                ),
                onTap: () => store.setReminder(null),
              ),
          ]),
          _Group(tr('App', 'App'), [
            _Choice<AppLook>(
              title: tr('Appearance', 'Aussehen'),
              value: store.look,
              options: {
                AppLook.system: tr('Like the phone', 'Wie das Handy'),
                AppLook.light: tr('Light', 'Hell'),
                AppLook.dark: tr('Dark', 'Dunkel'),
              },
              onChanged: store.setLook,
            ),
            _Choice<String>(
              title: tr('Language', 'Sprache'),
              value: store.langSetting ?? '',
              options: {
                '': tr('Like the phone', 'Wie das Handy'),
                'en': 'English',
                'de': 'Deutsch',
              },
              onChanged: (v) => store.setLanguage(v.isEmpty ? null : v),
            ),
            FutureBuilder(
              future: store.phone.canPinWidget(),
              builder: (context, can) => can.data == true
                  ? ListTile(
                      key: const Key('pinWidget'),
                      title: Text(
                        tr(
                          'Put the widget on your home screen',
                          'Widget auf den Startbildschirm legen',
                        ),
                      ),
                      onTap: store.phone.pinWidget,
                    )
                  : const SizedBox(),
            ),
          ]),
          _Group(tr('Account and sync', 'Konto und Sync'), [
            if (!store.signedIn)
              ListTile(
                key: const Key('connectAccount'),
                title: Text(tr('Connect an account', 'Konto verbinden')),
                subtitle: Text(
                  store.syncError == 'signed_out'
                      ? tr(
                          'You were signed out. Your progress is on this device.',
                          'Du wurdest abgemeldet. Dein Fortschritt ist auf diesem Gerät.',
                        )
                      : tr(
                          'Optional: for sync, league and coach',
                          'Optional: für Sync, Liga und Coach',
                        ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(
                  context,
                  AccountScreen(startWithLogin: store.email != null),
                ),
              )
            else ...[
              ListTile(
                title: Text(store.email!),
                subtitle: Text(_syncStatus(store)),
                trailing: store.syncing
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : IconButton(
                        tooltip: tr('Sync now', 'Jetzt synchronisieren'),
                        onPressed: store.sync,
                        icon: const Icon(Icons.sync),
                      ),
              ),
              SwitchListTile(
                title: Text(
                  tr(
                    'Show my name in the league',
                    'Meinen Namen in der Liga zeigen',
                  ),
                ),
                value: store.showName,
                onChanged: (v) => store.updateProfile(showName: v),
              ),
              SwitchListTile(
                title: Text(
                  tr(
                    'Sync sensitive areas and tell the coach',
                    'Sensible Bereiche synchronisieren und dem Coach nennen',
                  ),
                ),
                subtitle: Text(
                  tr(
                    'Health and beliefs. When you turn this off, the server deletes your whole history with your league points, and this device your chat with the coach. Your progress stays here.',
                    'Gesundheit und Glaube. Schaltest du es aus, löscht der Server deinen ganzen Verlauf samt Ligapunkten und dieses Gerät den Chat mit dem Coach. Dein Fortschritt bleibt hier.',
                  ),
                ),
                value: store.sensitiveOk,
                onChanged: (v) =>
                    guarded(context, () => store.setSensitiveConsent(v)),
              ),
              SwitchListTile(
                title: Text(tr('AI coach', 'KI-Coach')),
                subtitle: Text(
                  tr(
                    'Sends your messages and a short status through OpenRouter',
                    'Sendet deine Nachrichten und einen kurzen Stand über OpenRouter',
                  ),
                ),
                value: store.coachOk,
                onChanged: store.allowCoach,
              ),
              ListTile(
                title: Text(tr('Change password', 'Passwort ändern')),
                onTap: () => _changePassword(context),
              ),
              ListTile(
                title: Text(tr('Sign out', 'Abmelden')),
                onTap: store.signOut,
              ),
              ListTile(
                title: Text(
                  tr('Delete account', 'Konto löschen'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () async {
                  final password = await askText(
                    context,
                    title: tr('Delete account?', 'Konto löschen?'),
                    text: tr(
                      'This removes all your data from the server at once. Your progress stays on this device. Enter your password.',
                      'Das entfernt sofort alle deine Daten vom Server. Dein Fortschritt bleibt auf diesem Gerät. Gib dein Passwort ein.',
                    ),
                    action: tr('Delete', 'Löschen'),
                    obscure: true,
                  );
                  if (password != null &&
                      context.mounted &&
                      await guarded(
                        context,
                        () => store.deleteAccount(password),
                      ) &&
                      context.mounted) {
                    snack(context, tr('Account deleted.', 'Konto gelöscht.'));
                  }
                },
              ),
            ],
          ]),
          _Group(tr('Your data', 'Deine Daten'), [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(
                tr(
                  'Without an account your progress is only on this device and in its backup. Questgrove has no ads and no tracking.',
                  'Ohne Konto liegt dein Fortschritt nur auf diesem Gerät und in dessen Backup. Questgrove hat keine Werbung und kein Tracking.',
                ),
                style: context.type.bodySmall,
              ),
            ),
            ListTile(
              title: Text(
                tr(
                  'Export progress as text',
                  'Fortschritt als Text exportieren',
                ),
              ),
              onTap: () => store.phone.share(store.exportJson()),
            ),
            ListTile(
              title: Text(
                tr('Erase this device', 'Dieses Gerät zurücksetzen'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () async {
                if (await confirm(
                      context,
                      title: tr('Erase everything?', 'Alles löschen?'),
                      text: store.signedIn
                          ? tr(
                              'Your progress is removed from this device. What was synced stays in your account.',
                              'Dein Fortschritt wird von diesem Gerät entfernt. Was synchronisiert ist, bleibt im Konto.',
                            )
                          : tr(
                              'Your progress exists only on this device and cannot be restored.',
                              'Dein Fortschritt liegt nur auf diesem Gerät und lässt sich nicht wiederherstellen.',
                            ),
                      action: tr('Erase', 'Löschen'),
                    ) &&
                    context.mounted) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  await store.eraseDevice();
                }
              },
            ),
            ListTile(
              title: Text(tr('Licenses', 'Lizenzen')),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Questgrove',
                applicationVersion: '1.0.0',
              ),
            ),
          ]),
        ],
      ),
    );
  }

  static String _syncStatus(GroveStore store) {
    if (store.syncError case final code?) return errorText(code);
    final last = store.lastSync;
    if (last == null) return tr('Not synced yet', 'Noch nicht synchronisiert');
    return tr(
      'Synced at ${showMinutes(last.hour * 60 + last.minute)}',
      'Synchronisiert um ${showMinutes(last.hour * 60 + last.minute)}',
    );
  }

  static Future<void> _changePassword(BuildContext context) async {
    final store = StoreScope.read(context);
    final current = await askText(
      context,
      title: tr('Current password', 'Aktuelles Passwort'),
      obscure: true,
      action: tr('Continue', 'Weiter'),
    );
    if (current == null || !context.mounted) return;
    final next = await askText(
      context,
      title: tr('New password', 'Neues Passwort'),
      text: tr('At least 8 characters', 'Mindestens 8 Zeichen'),
      obscure: true,
    );
    if (next == null || !context.mounted) return;
    if (await guarded(
          context,
          () => store.api.call('POST', 'auth/password', {
            'current': current,
            'password': next,
          }),
        ) &&
        context.mounted) {
      snack(
        context,
        tr(
          'Password changed. Other devices are signed out.',
          'Passwort geändert. Andere Geräte sind abgemeldet.',
        ),
      );
    }
  }
}

Future<String?> askText(
  BuildContext context, {
  required String title,
  String? text,
  String initial = '',
  String? action,
  int? maxLength,
  bool obscure = false,
}) => showDialog<String>(
  context: context,
  builder: (context) => _TextDialog(
    title: title,
    text: text,
    initial: initial,
    action: action ?? tr('Save', 'Speichern'),
    maxLength: maxLength,
    obscure: obscure,
  ),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.text,
    required this.initial,
    required this.action,
    required this.maxLength,
    required this.obscure,
  });
  final String title, initial, action;
  final String? text;
  final int? maxLength;
  final bool obscure;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController _input;

  @override
  void initState() {
    super.initState();
    _input = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  // A password may begin or end with a space.
  void _done() =>
      Navigator.pop(context, widget.obscure ? _input.text : _input.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.text != null) ...[
          Text(widget.text!),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _input,
          autofocus: true,
          obscureText: widget.obscure,
          maxLength: widget.maxLength,
          onSubmitted: (_) => _done(),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('Cancel', 'Abbrechen')),
      ),
      FilledButton(onPressed: _done, child: Text(widget.action)),
    ],
  );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.type.titleLarge),
        const SizedBox(height: 10),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: children),
        ),
      ],
    ),
  );
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String title;
  final T value;
  final Map<T, String> options;
  final void Function(T) onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    trailing: Text(options[value]!, style: context.type.bodyLarge),
    onTap: () async {
      final picked = await showDialog<T>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(title),
          children: [
            for (final MapEntry(:key, value: label) in options.entries)
              SimpleDialogOption(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                onPressed: () => Navigator.pop(context, key),
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: context.type.bodyLarge)),
                    if (key == value)
                      Icon(Icons.check, color: context.grove.sprout),
                  ],
                ),
              ),
          ],
        ),
      );
      if (picked != null) onChanged(picked);
    },
  );
}
