import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/anim.dart';
import '../../theme/art.dart';

import 'unibot_repository.dart';
import '../../theme/svg_icon.dart';

const _services = <(String, String, IconData)>[
  ('ask', 'Ask', Icons.help_outline_rounded),
  ('explain', 'Explain a topic', Icons.lightbulb_outline_rounded),
  ('plan', 'Study plan', Icons.event_note_outlined),
  ('quiz', 'Quiz me', Icons.quiz_outlined),
  ('summarise', 'Summarise notes', Icons.short_text_rounded),
];

class UniBotScreen extends StatefulWidget {
  const UniBotScreen({
    super.key,
    required this.repository,
    required this.history,
    this.paperId,
    this.paperTitle,
    this.initialService = 'ask',
    this.initialText = '',
  });

  final UniBotRepository repository;

  /// Owned by the caller so the chat survives tab changes.
  final List<ChatMessage> history;
  final String? paperId;
  final String? paperTitle;
  final String initialService;
  final String initialText;

  @override
  State<UniBotScreen> createState() => _UniBotScreenState();
}

class _UniBotScreenState extends State<UniBotScreen> {
  late final _input = TextEditingController(text: widget.initialText);
  late String _service = widget.initialService;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    final question = ChatMessage(text, fromUser: true);
    setState(() {
      widget.history.add(question);
      _input.clear();
      _busy = true;
      _error = null;
    });
    try {
      final answer = await widget.repository.ask(
        List.of(widget.history),
        service: _service,
        paperId: widget.paperId,
      );
      widget.history.add(ChatMessage(answer, fromUser: false));
    } catch (_) {
      // Give the question back so it can be sent again.
      widget.history.remove(question);
      if (mounted) {
        _input.text = text;
        _error =
            'UniBot could not answer. You may have reached today\'s limit, or it is unavailable.';
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            widget.paperTitle ?? 'UniBot',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (widget.history.isNotEmpty)
          TextButton.icon(
            onPressed: _busy ? null : () => setState(widget.history.clear),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.tr('New chat')),
          ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (id, label, icon) in _services)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(icon, size: 18),
                    showCheckmark: false,
                    label: Text(context.tr(label)),
                    selected: _service == id,
                    onSelected: (_) => setState(() => _service = id),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: widget.history.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Motion(Anim.reading, height: 150, times: 2),
                      const SizedBox(height: 10),
                      Text(context.tr('Pick a service and type below.')),
                      const SizedBox(height: 16),
                      for (final starter in const [
                        'Explain photosynthesis',
                        'Plan my exam week',
                        'Quiz me on cell biology',
                      ])
                        ActionChip(
                          label: Text(context.tr(starter)),
                          onPressed: () => _input.text = context.tr(starter),
                        ),
                    ],
                  ),
                ))
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.history.length,
                  itemBuilder: (context, index) {
                    final message =
                        widget.history[widget.history.length - 1 - index];
                    return Align(
                      alignment: message.fromUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 520),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: message.fromUser
                              ? colors.secondaryContainer
                              : colors.surface,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: SelectableText(
                          message.text,
                          style: TextStyle(color: colors.onSurface),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_busy) const LogoLoader(size: 56),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(context.tr(_error!)),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _input,
            minLines: 1,
            maxLines: 4,
            maxLength: 4000,
            decoration: InputDecoration(
              hintText: context.tr('Type your question'),
              counterText: '',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              suffixIcon: IconButton(
                tooltip: context.tr('Send'),
                onPressed: _busy ? null : _send,
                icon: const SvgIcon('paperplane', size: 22),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
