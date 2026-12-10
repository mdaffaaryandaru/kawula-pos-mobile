import 'dart:async';

import 'package:flutter/material.dart';

class ForceOfflineWarningDialog extends StatefulWidget {
  const ForceOfflineWarningDialog({super.key});

  @override
  State<ForceOfflineWarningDialog> createState() =>
      _ForceOfflineWarningDialogState();
}

class _ForceOfflineWarningDialogState extends State<ForceOfflineWarningDialog> {
  static const _countdownDuration = 10;

  Timer? _timer;
  int _remainingSeconds = _countdownDuration;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds == 0) _timer?.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canAcknowledge = _remainingSeconds == 0;
    final buttonLabel = canAcknowledge ? 'OK' : 'OK ($_remainingSeconds)';

    return PopScope<void>(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 68,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  'PERHATIAN!',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'OFFLINE MODE TIDAK AKAN MEMPERBARUI DATA DARI ADMIN!',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Meskipun perangkat terhubung ke internet, data produk dan '
                  'pengaturan dari Admin tidak akan diperbarui selama '
                  'Offline Mode aktif.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  'Silakan aktifkan Online Mode jika ingin mendapatkan '
                  'pembaruan data terbaru dari Admin.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: canAcknowledge
                        ? () => Navigator.of(context).pop(true)
                        : null,
                    child: Text(buttonLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
