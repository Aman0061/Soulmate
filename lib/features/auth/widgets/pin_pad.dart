import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onCompleted,
    this.title,
    this.subtitle,
    this.errorText,
  });

  final ValueChanged<String> onCompleted;
  final String? title;
  final String? subtitle;
  final String? errorText;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  final List<int> _digits = [];

  void _addDigit(int digit) {
    if (_digits.length >= 4) return;
    setState(() => _digits.add(digit));
    if (_digits.length == 4) {
      widget.onCompleted(_digits.join());
    }
  }

  void _removeDigit() {
    if (_digits.isEmpty) return;
    setState(() => _digits.removeLast());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.title != null) ...[
          Text(
            widget.title!,
            textAlign: TextAlign.center,
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1D1B20),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (widget.subtitle != null) ...[
          Text(
            widget.subtitle!,
            textAlign: TextAlign.center,
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF7D7A74),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final filled = i < _digits.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? const Color(0xFFF35C38) : Colors.transparent,
                border: Border.all(color: const Color(0xFFF35C38), width: 1.5),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 20,
          child: widget.errorText != null
              ? Text(
                  widget.errorText!,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFD92D20),
                  ),
                )
              : null,
        ),
        const SizedBox(height: 24),
        _buildKeypad(),
      ],
    );
  }

  Widget _buildKeypad() {
    const layout = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: layout.map((row) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((key) {
              if (key.isEmpty) {
                return const SizedBox(width: 72, height: 72);
              }
              if (key == '⌫') {
                return _KeypadButton(
                  onTap: _removeDigit,
                  child: const Icon(
                    Icons.backspace_outlined,
                    color: Color(0xFF1D1B20),
                    size: 22,
                  ),
                );
              }
              return _KeypadButton(
                onTap: () => _addDigit(int.parse(key)),
                child: Text(
                  key,
                  style: GoogleFonts.manrope(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1D1B20),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 72, height: 72, child: Center(child: child)),
        ),
      ),
    );
  }
}
