import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';

class ChatComposer extends StatefulWidget {
  final bool enabled;
  final Future<void> Function(String) onSend;
  final VoidCallback? onAttach;
  const ChatComposer({required this.enabled, required this.onSend, this.onAttach, super.key});
  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _controller = TextEditingController();
  bool _saving = false;
  bool _failed = false;
  bool get _tooLarge => utf8.encode(_controller.text).length > 32768;
  bool get _canSend => widget.enabled && !_saving && !_tooLarge && _controller.text.trim().isNotEmpty;
  Future<void> _send() async {
    if (!_canSend) return;
    final draft = _controller.text;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSend(draft);
      if (mounted && _controller.text == draft) _controller.clear();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final error = _tooLarge
        ? t.chat.tooLarge
        : _failed
        ? t.chat.saveFailed
        : null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(22),
                border: error != null ? Border.all(color: colors.error) : null,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.onAttach != null)
                    IconButton(
                      tooltip: t.chat.attach,
                      onPressed: widget.enabled ? widget.onAttach : null,
                      icon: const Icon(Icons.attach_file, size: 20),
                      color: colors.onSurfaceVariant,
                    ),
                  Expanded(
                    child: CallbackShortcuts(
                      bindings: {
                        const SingleActivator(LogicalKeyboardKey.enter, control: true): _send,
                        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _send,
                      },
                      child: TextField(
                        controller: _controller,
                        enabled: widget.enabled && !_saving,
                        minLines: 1,
                        maxLines: 5,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        onChanged: (_) => setState(() => _failed = false),
                        decoration: InputDecoration(
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.fromLTRB(widget.onAttach == null ? 10 : 2, 12, 8, 12),
                          hintText: t.chat.placeholder(
                            shortcut: switch (Theme.of(context).platform) {
                              TargetPlatform.macOS || TargetPlatform.iOS => t.chat.sendShortcutMac,
                              _ => t.chat.sendShortcut,
                            },
                          ),
                          hintStyle: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: t.chat.send,
                    onPressed: _canSend ? _send : null,
                    iconSize: 18,
                    style: IconButton.styleFrom(fixedSize: const Size(36, 36), minimumSize: const Size(36, 36), padding: EdgeInsets.zero),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                ],
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(left: 14, top: 6),
                child: Text(error, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.error)),
              ),
          ],
        ),
      ),
    );
  }
}
