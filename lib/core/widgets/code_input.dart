import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Input kode berupa kotak-kotak (OTP 6 angka, kode undangan 8 karakter).
/// Di baliknya ada satu TextField tersembunyi, jadi tempel kode & isi otomatis tetap berfungsi.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.numeric = true,
    this.onCompleted,
    this.autofocus = true,
  });

  final TextEditingController controller;
  final int length;
  final bool numeric;
  final ValueChanged<String>? onCompleted;
  final bool autofocus;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
    _focus.addListener(() => setState(() {}));
    if (widget.autofocus) WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _onChange() {
    setState(() {});
    final v = widget.controller.text;
    if (v.length == widget.length) widget.onCompleted?.call(v);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = widget.controller.text;
    final boxHeight = widget.length > 6 ? 54.0 : 60.0;
    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: Stack(
        children: [
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: boxHeight,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                keyboardType: widget.numeric ? TextInputType.number : TextInputType.visiblePassword,
                textCapitalization: TextCapitalization.characters,
                autofillHints: widget.numeric ? const [AutofillHints.oneTimeCode] : null,
                maxLength: widget.length,
                inputFormatters: [
                  widget.numeric
                      ? FilteringTextInputFormatter.digitsOnly
                      : FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  TextInputFormatter.withFunction(
                    (oldV, newV) => newV.copyWith(text: newV.text.toUpperCase()),
                  ),
                ],
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) SizedBox(width: widget.length > 6 && i == widget.length ~/ 2 ? 14 : 8),
                Expanded(
                  child: Builder(builder: (context) {
                    final active = _focus.hasFocus && i == text.length.clamp(0, widget.length - 1);
                    return Container(
                      height: boxHeight,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.bgCard,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: active ? c.primary : c.border, width: active ? 2 : 1.5),
                      ),
                      child: Text(
                        i < text.length ? text[i] : '',
                        style: (widget.length > 6 ? AppText.title : AppText.h2).copyWith(color: c.textPrimary),
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
