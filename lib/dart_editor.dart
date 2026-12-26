import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Keep Tab available for focus traversal. Ctrl/Cmd+Enter checks the answer.
class DartEditor extends StatefulWidget {
  const DartEditor({
    super.key,
    required this.controller,
    required this.label,
    required this.lines,
    required this.onCheck,
    required this.onEdit,
    required this.readOnly,
  });
  final TextEditingController controller;
  final String label;
  final int lines;
  final VoidCallback onCheck;
  final VoidCallback onEdit;
  final bool readOnly;

  @override
  State<DartEditor> createState() => _DartEditorState();
}

class _DartEditorState extends State<DartEditor> {
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  void _insert(String token) {
    if (widget.readOnly) return;
    final old = widget.controller.value;
    if (!old.composing.isCollapsed) return;
    final selection = old.selection.isValid
        ? old.selection
        : TextSelection.collapsed(offset: old.text.length);
    final updated = old.text.replaceRange(
      selection.start,
      selection.end,
      token,
    );
    if (updated.length > 512) return;
    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: selection.start + token.length,
      ),
    );
    widget.onEdit();
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final symbols = widget.lines == 2
        ? const ['*', '+', '-', '(', ')', '>', '<', '=', '?', ':']
        : const [
            '  ',
            '{',
            '}',
            ';',
            '(',
            ')',
            '[',
            ']',
            '=',
            '>',
            '<',
            '+',
            '-',
            '*',
            '.',
            ',',
            '?',
            ':',
          ];
    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter, control: true):
                  widget.onCheck,
              const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                  widget.onCheck,
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  focus.unfocus(),
            },
            child: TextField(
              controller: widget.controller,
              focusNode: focus,
              readOnly: widget.readOnly,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.none,
              minLines: widget.lines,
              maxLines: 9,
              maxLength: 512,
              inputFormatters: [const _Indent()],
              onChanged: (_) => widget.onEdit(),
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: width < 420 ? 14 : 16,
                height: 1.45,
              ),
              decoration: InputDecoration(
                labelText: widget.label,
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: colors.surfaceContainerLowest,
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          if (width < 740 ||
              const [
                TargetPlatform.android,
                TargetPlatform.iOS,
              ].contains(Theme.of(context).platform))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final token in symbols)
                      Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: colors.surfaceContainerHigh,
                            minimumSize: const Size.square(48),
                          ),
                          onPressed: widget.readOnly
                              ? null
                              : () => _insert(token),
                          child: token == '  '
                              ? const Icon(
                                  Icons.format_indent_increase,
                                  semanticLabel: 'Insert two spaces',
                                )
                              : Text(
                                  token,
                                  semanticsLabel: 'Insert $token',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 18,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Indent extends TextInputFormatter {
  const _Indent();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Preserve pasted code, active IME composition and replacements verbatim.
    final start = oldValue.selection.start;
    if (!oldValue.selection.isCollapsed ||
        start < 1 ||
        !newValue.composing.isCollapsed ||
        newValue.selection.start != start + 1 ||
        newValue.text != oldValue.text.replaceRange(start, start, '\n')) {
      return newValue;
    }
    final line = oldValue.text.substring(
      oldValue.text.lastIndexOf('\n', start - 1) + 1,
      start,
    );
    final indent =
        RegExp(r'^ *').firstMatch(line)![0]! +
        (line.trimRight().endsWith('{') ? '  ' : '');
    if (indent.isEmpty || newValue.text.length + indent.length > 512) {
      return newValue;
    }
    return TextEditingValue(
      text: newValue.text.replaceRange(start + 1, start + 1, indent),
      selection: TextSelection.collapsed(offset: start + 1 + indent.length),
    );
  }
}
