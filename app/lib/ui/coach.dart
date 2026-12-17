import 'package:material_ui/material_ui.dart';

import '../text.dart';
import '../theme.dart';
import 'account.dart';
import 'common.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _input = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send([String? ready]) async {
    final text = (ready ?? _input.text).trim();
    if (text.isEmpty || _busy) return;
    final store = StoreScope.read(context);
    _input.clear();
    setState(() => _busy = true);
    final ok = await guarded(context, () => store.ask(text));
    if (!mounted) return;
    // Keep the text when it could not be sent.
    if (!ok && _input.text.isEmpty) _input.text = text;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), g = context.grove;
    final ready = store.signedIn && store.coachOk;
    final chat = store.chat;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Coach'),
        actions: [
          if (chat.isNotEmpty)
            IconButton(
              tooltip: tr('Delete chat', 'Chat löschen'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(
                  context,
                  title: tr('Delete the chat?', 'Chat löschen?'),
                  text: tr(
                    'It is stored only on this device and cannot be restored.',
                    'Er liegt nur auf diesem Gerät und lässt sich nicht wiederherstellen.',
                  ),
                  action: tr('Delete', 'Löschen'),
                )) {
                  store.clearChat();
                }
              },
            ),
        ],
      ),
      body: !ready
          ? (store.signedIn ? const CoachConsent() : const NeedsAccount())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: chat.isEmpty
                        ? ListView(
                            padding: pagePadding(context),
                            children: [
                              const SizedBox(height: 24),
                              Text(
                                tr(
                                  'What is on your mind, ${store.name}?',
                                  'Was beschäftigt dich, ${store.name}?',
                                ),
                                style: context.type.headlineMedium,
                              ),
                              const SizedBox(height: 20),
                              for (final q in [
                                tr(
                                  'I have no motivation today',
                                  'Ich habe heute keine Motivation',
                                ),
                                tr(
                                  'Which quest should I start with?',
                                  'Mit welcher Quest soll ich anfangen?',
                                ),
                                tr(
                                  'How do I keep going after a bad week?',
                                  'Wie mache ich nach einer schlechten Woche weiter?',
                                ),
                              ]) ...[
                                Panel(
                                  onTap: () => _send(q),
                                  child: Text(
                                    q,
                                    style: context.type.titleMedium,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ],
                          )
                        : ListView.builder(
                            reverse: true,
                            padding: pagePadding(context, bottom: 12),
                            itemCount: chat.length + (_busy ? 1 : 0),
                            itemBuilder: (context, i) {
                              if (_busy && i == 0) {
                                return const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: EdgeInsets.all(14),
                                    child: SizedBox.square(
                                      dimension: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final m =
                                  chat[chat.length - 1 - i + (_busy ? 1 : 0)];
                              return Align(
                                alignment: m.mine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * .78,
                                  ),
                                  decoration: BoxDecoration(
                                    color: m.mine ? g.sprout : g.surface,
                                    borderRadius: BorderRadius.circular(18)
                                        .copyWith(
                                          bottomRight: m.mine
                                              ? const Radius.circular(5)
                                              : null,
                                          bottomLeft: m.mine
                                              ? null
                                              : const Radius.circular(5),
                                        ),
                                  ),
                                  child: SelectableText(
                                    m.text,
                                    style: context.type.bodyLarge!.copyWith(
                                      color: m.mine ? g.onSprout : g.ink,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 10, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: 2000,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: tr(
                                'Message to the AI coach',
                                'Nachricht an den KI-Coach',
                              ),
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: tr('Send', 'Senden'),
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(50),
                          ),
                          onPressed: _busy ? null : _send,
                          icon: const Icon(Icons.arrow_upward),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
