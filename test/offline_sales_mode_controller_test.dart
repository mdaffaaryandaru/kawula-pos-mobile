import 'package:flutter_test/flutter_test.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';

void main() {
  late OfflineSalesModeController controller;

  setUp(() {
    controller = OfflineSalesModeController();
  });

  tearDown(() async {
    await controller.close();
  });

  test('starts in automatic mode', () {
    expect(controller.mode, OfflineSalesMode.automatic);
  });

  test('changes to force offline and back to automatic', () {
    controller.setMode(OfflineSalesMode.forceOffline);
    expect(controller.mode, OfflineSalesMode.forceOffline);

    controller.setMode(OfflineSalesMode.automatic);
    expect(controller.mode, OfflineSalesMode.automatic);
  });

  test('notifies listeners when the mode changes', () async {
    final changes = <OfflineSalesMode>[];
    final subscription = controller.modeChanges.listen(changes.add);

    controller.setMode(OfflineSalesMode.forceOffline);
    controller.setMode(OfflineSalesMode.automatic);

    expect(changes, [
      OfflineSalesMode.forceOffline,
      OfflineSalesMode.automatic,
    ]);

    await subscription.cancel();
  });

  test('does not emit duplicate mode changes', () async {
    final changes = <OfflineSalesMode>[];
    final subscription = controller.modeChanges.listen(changes.add);

    controller.setMode(OfflineSalesMode.automatic);
    controller.setMode(OfflineSalesMode.forceOffline);
    controller.setMode(OfflineSalesMode.forceOffline);

    expect(changes, [OfflineSalesMode.forceOffline]);

    await subscription.cancel();
  });

  test('resetToAutomatic restores automatic mode', () {
    controller.setMode(OfflineSalesMode.forceOffline);

    controller.resetToAutomatic();

    expect(controller.mode, OfflineSalesMode.automatic);
  });

  test('operates independently from network status', () {
    controller.setMode(OfflineSalesMode.forceOffline);

    expect(controller.mode, OfflineSalesMode.forceOffline);
  });

  test('closes its stream and rejects changes after closing', () async {
    var completed = false;
    final subscription = controller.modeChanges.listen(
      (_) {},
      onDone: () {
        completed = true;
      },
    );

    await controller.close();

    expect(completed, isTrue);
    expect(
      () => controller.setMode(OfflineSalesMode.forceOffline),
      throwsStateError,
    );

    await subscription.cancel();
  });
}
