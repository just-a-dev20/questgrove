import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';
import 'common.dart';

/// Shown where a feature needs the server.
class NeedsAccount extends StatelessWidget {
  const NeedsAccount({super.key});

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.cloud_outlined,
    title: tr('This needs an account', 'Dafür brauchst du ein Konto'),
    text: tr(
      'League, coach and sync run on a Questgrove server. Everything else works without one.',
      'Liga, Coach und Sync laufen auf einem Questgrove-Server. Alles andere geht auch ohne.',
    ),
    action: tr('Connect', 'Verbinden'),
    onAction: () => open(context, const AccountScreen()),
  );
}

/// Asks before the first message goes to the AI.
class CoachConsent extends StatelessWidget {
  const CoachConsent({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return EmptyState(
      icon: Icons.forum_outlined,
      title: tr('Before you start', 'Bevor es losgeht'),
      text: tr(
        'The coach is an AI and can be wrong. It does not replace professional advice.\n\nYour messages, your name, goals, level, streak, areas and quests of today go to your server (${Uri.parse(store.server).host}) and from there through OpenRouter to the provider of the AI. Sensitive areas are left out unless you allowed them. The chat is stored only on this device.\n\nIn an emergency call 112.',
        'Der Coach ist eine KI und kann sich irren. Er ersetzt keinen fachlichen Rat.\n\nDeine Nachrichten, dein Name, Ziele, Level, Serie, Bereiche und Quests von heute gehen an deinen Server (${Uri.parse(store.server).host}) und von dort über OpenRouter an den Anbieter der KI. Sensible Bereiche bleiben außen vor, wenn du sie nicht erlaubt hast. Der Chat wird nur auf diesem Gerät gespeichert.\n\nIm Notfall ruf die 112.',
      ),
      action: tr('I agree', 'Einverstanden'),
      onAction: () => store.allowCoach(true),
    );
  }
}

/// Server address, then sign-in or sign-up.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, this.startWithLogin = false});
  final bool startWithLogin;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _server = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _login = widget.startWithLogin;
  bool _editServer = false;
  bool _sensitive = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final store = StoreScope.read(context);
    _server.text = store.server;
    _email.text = store.email ?? '';
    _editServer = store.server.isEmpty;
  }

  @override
  void dispose() {
    _server.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(GroveStore store) job) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job(StoreScope.read(context));
    } on ApiException catch (e) {
      _error = errorText(e.code);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _connect() => _run((store) async {
    if (_server.text.trim().isEmpty) {
      throw const ApiException('invalid_address');
    }
    await store.setServer(_server.text);
    _server.text = store.server;
    _editServer = false;
  });

  Future<void> _enter() => _run((store) async {
    if (_login) {
      var replace = false;
      if (store.game.xp > 0) {
        final choice = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              tr('Progress on this device', 'Fortschritt auf diesem Gerät'),
            ),
            content: Text(
              tr(
                'Add it to the account, or drop it and use only what is in the account?',
                'Zum Konto hinzufügen, oder verwerfen und nur den Stand aus dem Konto nutzen?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr('Drop', 'Verwerfen')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr('Add', 'Hinzufügen')),
              ),
            ],
          ),
        );
        if (choice == null) return;
        replace = choice;
      }
      await store.signIn(_email.text, _password.text, replace: replace);
    } else {
      await store.signUp(_email.text, _password.text, sensitive: _sensitive);
    }
    if (mounted) Navigator.pop(context);
  });

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Account', 'Konto'))),
      body: ListView(
        padding: pagePadding(context),
        children: [
          if (_editServer) ...[
            Text(
              tr(
                'Questgrove has no central service. Enter the address of a server that you or someone you trust runs.',
                'Questgrove hat keinen zentralen Dienst. Gib die Adresse eines Servers ein, den du oder jemand betreibt, dem du vertraust.',
              ),
              style: context.type.bodyLarge,
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('server'),
              controller: _server,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onSubmitted: (_) => _connect(),
              decoration: InputDecoration(
                labelText: tr('Server address', 'Server-Adresse'),
                hintText: 'https://grove.example.org',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('connect'),
              onPressed: _busy ? null : _connect,
              child: Text(tr('Connect', 'Verbinden')),
            ),
          ] else ...[
            Panel(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      Uri.parse(store.server).host,
                      style: context.type.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _editServer = true),
                    child: Text(tr('Change', 'Ändern')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(tr('New account', 'Neues Konto')),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(tr('Sign in', 'Anmelden')),
                ),
              ],
              showSelectedIcon: false,
              selected: {_login},
              onSelectionChanged: (v) => setState(() {
                _login = v.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 20),
            AutofillGroup(
              child: Column(
                children: [
                  TextField(
                    key: const Key('email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: tr('Email', 'E-Mail'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('password'),
                    controller: _password,
                    obscureText: true,
                    autofillHints: [
                      _login
                          ? AutofillHints.password
                          : AutofillHints.newPassword,
                    ],
                    onSubmitted: (_) => _enter(),
                    decoration: InputDecoration(
                      labelText: tr('Password', 'Passwort'),
                      helperText: _login
                          ? null
                          : tr('At least 8 characters', 'Mindestens 8 Zeichen'),
                    ),
                  ),
                ],
              ),
            ),
            if (!_login && store.game.hasSensitive) ...[
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _sensitive,
                onChanged: (v) => setState(() => _sensitive = v!),
                title: Text(
                  tr(
                    'Store my sensitive areas on the server and tell the coach about them',
                    'Meine sensiblen Bereiche auf dem Server speichern und dem Coach nennen',
                  ),
                ),
                subtitle: Text(
                  tr(
                    'They can reveal something about your health or beliefs. Without this, your progress is not synced while you have such an area.',
                    'Sie können etwas über deine Gesundheit oder deinen Glauben verraten. Ohne Zustimmung wird nichts synchronisiert, solange du so einen Bereich hast.',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('enter'),
              onPressed: _busy ? null : _enter,
              child: Text(
                _login
                    ? tr('Sign in', 'Anmelden')
                    : tr('Create account', 'Konto erstellen'),
              ),
            ),
            if (_login)
              TextButton(
                onPressed: () => open(context, const _ResetScreen()),
                child: Text(tr('Forgot password?', 'Passwort vergessen?')),
              ),
          ],
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _error!,
                style: context.type.bodyLarge!.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResetScreen extends StatefulWidget {
  const _ResetScreen();

  @override
  State<_ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<_ResetScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final api = StoreScope.read(context).api;
    if (!_sent) {
      if (await guarded(
        context,
        () => api.call('POST', 'auth/reset-request', {
          'email': _email.text,
          'lang': lang,
        }),
      )) {
        setState(() => _sent = true);
      }
    } else if (await guarded(
          context,
          () => api.call('POST', 'auth/reset', {
            'email': _email.text,
            'code': _code.text,
            'password': _password.text,
          }),
        ) &&
        mounted) {
      snack(
        context,
        tr(
          'Password changed. Sign in with it now.',
          'Passwort geändert. Melde dich jetzt damit an.',
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('New password', 'Neues Passwort'))),
    body: ListView(
      padding: pagePadding(context),
      children: [
        TextField(
          controller: _email,
          enabled: !_sent,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: InputDecoration(labelText: tr('Email', 'E-Mail')),
        ),
        if (_sent) ...[
          const SizedBox(height: 14),
          Text(
            tr(
              'If there is an account with this address, a 6-digit code is on its way.',
              'Falls es ein Konto zu dieser Adresse gibt, ist ein 6-stelliger Code unterwegs.',
            ),
            style: context.type.bodyMedium,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: InputDecoration(labelText: tr('Code', 'Code')),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(
              labelText: tr('New password', 'Neues Passwort'),
              helperText: tr('At least 8 characters', 'Mindestens 8 Zeichen'),
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _next,
          child: Text(
            _sent
                ? tr('Set password', 'Passwort setzen')
                : tr('Send code', 'Code senden'),
          ),
        ),
      ],
    ),
  );
}
