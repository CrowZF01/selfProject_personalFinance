import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/services/app_lock.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/pastel_background.dart';
import 'pin_entry.dart';

enum PinTask { create, change, disable }

/// Memasang, mengganti, atau mematikan PIN. Menutup dengan `true` bila berhasil.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, required this.task});

  final PinTask task;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  late bool _verified = widget.task == PinTask.create;
  String? _first;

  Future<String?> _complete(String pin) async {
    if (!_verified) {
      if (!await AppLock.instance.check(pin)) return AppStrings.t('lock.wrong');
      if (widget.task == PinTask.disable) {
        await AppLock.instance.disable();
        _close();
        return null;
      }
      setState(() => _verified = true);
      return null;
    }
    if (_first == null) {
      if (pin.split('').toSet().length == 1 || '0123456789'.contains(pin)) {
        return AppStrings.t('lock.weak');
      }
      setState(() => _first = pin);
      return null;
    }
    if (_first != pin) {
      setState(() => _first = null);
      return AppStrings.t('lock.mismatch');
    }
    try {
      await AppLock.instance.setPin(pin);
    } catch (_) {
      return AppStrings.t('lock.save_failed');
    }
    Haptics.success();
    _close();
    return null;
  }

  void _close() {
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final title = !_verified
        ? 'lock.enter_old'
        : _first == null
            ? 'lock.new'
            : 'lock.repeat';
    return PastelBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.onSurface,
        ),
        body: SafeArea(
          child: PinEntry(
            title: AppStrings.t(title),
            subtitle: _verified ? AppStrings.t('lock.setup_note') : null,
            onComplete: _complete,
          ),
        ),
      ),
    );
  }
}
