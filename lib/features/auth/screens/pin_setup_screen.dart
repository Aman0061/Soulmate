import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/pin_provider.dart';
import '../widgets/pin_pad.dart';

enum PinSetupMode { create, confirmToDisable }

class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key, this.mode = PinSetupMode.create});

  final PinSetupMode mode;

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  int _step = 0; // 0 = ввод нового PIN, 1 = подтверждение (только для mode == create)
  String? _firstPin;
  String? _error;
  int _resetCounter = 0;

  Future<void> _handleCreateStep(String pin) async {
    if (_step == 0) {
      setState(() {
        _firstPin = pin;
        _step = 1;
        _error = null;
        _resetCounter++;
      });
      return;
    }
    if (pin == _firstPin) {
      await ref.read(pinProvider.notifier).setPin(pin);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = 'PIN-коды не совпадают, попробуйте снова';
        _resetCounter++;
      });
    }
  }

  Future<void> _handleDisableStep(String pin) async {
    final ok = await ref.read(pinProvider.notifier).verify(pin);
    if (!mounted) return;
    if (ok) {
      await ref.read(pinProvider.notifier).clearPin();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = 'Неверный PIN-код';
        _resetCounter++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDisable = widget.mode == PinSetupMode.confirmToDisable;
    final title = isDisable
        ? 'Введите текущий PIN-код'
        : (_step == 0 ? 'Придумайте PIN-код' : 'Повторите PIN-код');

    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38)),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: PinPad(
            key: ValueKey('${widget.mode}-$_step-$_resetCounter'),
            title: title,
            errorText: _error,
            onCompleted: isDisable ? _handleDisableStep : _handleCreateStep,
          ),
        ),
      ),
    );
  }
}
