import 'dart:async';

enum OfflineSalesMode { automatic, forceOffline }

class OfflineSalesModeController {
  OfflineSalesMode _mode = OfflineSalesMode.automatic;
  final StreamController<OfflineSalesMode> _modeChanges =
      StreamController<OfflineSalesMode>.broadcast(sync: true);

  OfflineSalesMode get mode => _mode;

  Stream<OfflineSalesMode> get modeChanges => _modeChanges.stream;

  void setMode(OfflineSalesMode mode) {
    if (_modeChanges.isClosed) {
      throw StateError('Offline sales mode controller is closed.');
    }
    if (mode == _mode) return;

    _mode = mode;
    _modeChanges.add(mode);
  }

  void resetToAutomatic() => setMode(OfflineSalesMode.automatic);

  Future<void> close() => _modeChanges.close();
}
