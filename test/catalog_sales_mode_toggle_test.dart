import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/products/presentation/widgets/catalog_offline_status_widgets.dart';

void main() {
  late OfflineSalesModeController salesModeController;
  late _FakeNetworkStatusController networkStatusController;
  var salesModeControllerClosed = false;

  setUp(() {
    salesModeController = OfflineSalesModeController();
    networkStatusController = _FakeNetworkStatusController();
    salesModeControllerClosed = false;
  });

  tearDown(() async {
    if (!salesModeControllerClosed) {
      await salesModeController.close();
    }
    await networkStatusController.close();
  });

  Future<void> pumpBanner(
    WidgetTester tester, {
    Future<int>? queueCount,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogOfflineStatusBanner(
            status: networkStatusController.status,
            salesModeController: salesModeController,
            queueCount: queueCount ?? Future.value(0),
            autoCloseSettingsError: null,
            onOpenQueue: () {},
            buildAutoCloseWarning: (_, _) => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts with the switch off in automatic mode', (tester) async {
    await pumpBanner(tester);

    expect(salesModeController.mode, OfflineSalesMode.automatic);
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('sales-mode-switch')))
          .value,
      isFalse,
    );
    expect(find.text('Mode Penjualan'), findsOneWidget);
    expect(find.text('Otomatis'), findsOneWidget);
    expect(
      find.text('Antrean dapat disinkronkan setelah PIN dipastikan.'),
      findsOneWidget,
    );
  });

  testWidgets('turning the switch on selects offline mode', (tester) async {
    await pumpBanner(tester);

    await tester.tap(find.byKey(const ValueKey('sales-mode-switch')));
    await tester.pump();

    expect(find.text('PERHATIAN!'), findsOneWidget);
    expect(salesModeController.mode, OfflineSalesMode.automatic);
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('PERHATIAN!'), findsNothing);
    expect(salesModeController.mode, OfflineSalesMode.forceOffline);
    expect(find.text('Offline'), findsOneWidget);
    expect(
      find.text(
        'Transaksi baru tersimpan di perangkat. Sinkronisasi manual '
        'tetap diperbolehkan.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('turning the switch off selects automatic mode', (tester) async {
    salesModeController.setMode(OfflineSalesMode.forceOffline);
    await pumpBanner(tester);

    await tester.tap(find.byKey(const ValueKey('sales-mode-switch')));
    await tester.pumpAndSettle();

    expect(salesModeController.mode, OfflineSalesMode.automatic);
    expect(find.text('Otomatis'), findsOneWidget);
  });

  testWidgets('reflects mode changes made outside the switch', (tester) async {
    await pumpBanner(tester);

    salesModeController.setMode(OfflineSalesMode.forceOffline);
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('sales-mode-switch')))
          .value,
      isTrue,
    );
    expect(find.text('Offline'), findsOneWidget);
  });

  testWidgets('changing sales mode does not change actual network status', (
    tester,
  ) async {
    await pumpBanner(tester);
    expect(networkStatusController.status, OfflineNetworkStatus.online);

    await tester.tap(find.byKey(const ValueKey('sales-mode-switch')));
    await tester.pump();

    expect(salesModeController.mode, OfflineSalesMode.automatic);
    expect(find.text('PERHATIAN!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(salesModeController.mode, OfflineSalesMode.forceOffline);
    expect(networkStatusController.status, OfflineNetworkStatus.online);
    expect(find.text('Koneksi internet'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
  });

  testWidgets('shows online connection and offline sales mode separately', (
    tester,
  ) async {
    salesModeController.setMode(OfflineSalesMode.forceOffline);
    await pumpBanner(tester);

    expect(find.text('Koneksi internet'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('sales-mode-switch')))
          .value,
      isTrue,
    );
  });

  testWidgets('shows offline connection and automatic sales mode separately', (
    tester,
  ) async {
    networkStatusController.markOffline();
    await pumpBanner(tester);

    expect(find.text('Koneksi internet'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Otomatis'), findsOneWidget);
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey('sales-mode-switch')))
          .value,
      isFalse,
    );
  });

  testWidgets('shows the checking connection state separately', (tester) async {
    networkStatusController.markChecking();
    await pumpBanner(tester);

    expect(find.text('Memeriksa koneksi'), findsOneWidget);
    expect(find.text('Otomatis'), findsOneWidget);
  });

  testWidgets('uses distinct colors for each online and mode combination', (
    tester,
  ) async {
    await pumpBanner(tester);
    var banner = tester.widget<Container>(
      find.byKey(const ValueKey('catalog-sales-status-banner')),
    );
    expect(
      (banner.decoration! as BoxDecoration).color,
      const Color(0xFFE8F7F0),
    );

    salesModeController.setMode(OfflineSalesMode.forceOffline);
    await tester.pumpAndSettle();
    banner = tester.widget<Container>(
      find.byKey(const ValueKey('catalog-sales-status-banner')),
    );
    expect(
      (banner.decoration! as BoxDecoration).color,
      const Color(0xFFEAF2FF),
    );

    networkStatusController.markOffline();
    await pumpBanner(tester);
    banner = tester.widget<Container>(
      find.byKey(const ValueKey('catalog-sales-status-banner')),
    );
    expect(
      (banner.decoration! as BoxDecoration).color,
      const Color(0xFFFBF2D6),
    );

    salesModeController.setMode(OfflineSalesMode.automatic);
    await tester.pumpAndSettle();
    banner = tester.widget<Container>(
      find.byKey(const ValueKey('catalog-sales-status-banner')),
    );
    expect(
      (banner.decoration! as BoxDecoration).color,
      const Color(0xFFFBF2D6),
    );
  });

  testWidgets('keeps queue count and manual sync action in the banner', (
    tester,
  ) async {
    var openedQueue = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogOfflineStatusBanner(
            status: OfflineNetworkStatus.online,
            salesModeController: salesModeController,
            queueCount: Future.value(2),
            autoCloseSettingsError: null,
            onOpenQueue: () => openedQueue = true,
            buildAutoCloseWarning: (_, _) => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 transaksi Menunggu dikirim.'), findsOneWidget);
    await tester.tap(find.text('Sinkronkan'));
    expect(openedQueue, isTrue);
  });

  testWidgets('hides queue count in compact sales status when disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogOfflineStatusBanner(
            status: OfflineNetworkStatus.online,
            salesModeController: salesModeController,
            queueCount: Future.value(2),
            autoCloseSettingsError: null,
            onOpenQueue: () {},
            buildAutoCloseWarning: (_, _) => null,
            showStatusAndMode: false,
            showQueueInfo: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 transaksi Menunggu dikirim.'), findsNothing);
    expect(find.text('Sinkronkan'), findsNothing);
  });

  testWidgets('shows queue count and sync action in management status panel', (
    tester,
  ) async {
    var openedQueue = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfflineSalesStatusPanel(
            networkStatusController: networkStatusController,
            salesModeController: salesModeController,
            queueCount: Future.value(2),
            onOpenQueue: () => openedQueue = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 transaksi Menunggu dikirim.'), findsOneWidget);
    await tester.tap(find.text('Sinkronkan'));
    expect(openedQueue, isTrue);
  });

  testWidgets('fits a narrow screen without layout errors', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    salesModeController.setMode(OfflineSalesMode.forceOffline);

    await pumpBanner(tester, queueCount: Future.value(3));

    expect(tester.takeException(), isNull);
  });

  testWidgets('cleans up the mode stream subscription on dispose', (
    tester,
  ) async {
    await pumpBanner(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    salesModeController.setMode(OfflineSalesMode.forceOffline);
    await salesModeController.close();
    salesModeControllerClosed = true;

    expect(tester.takeException(), isNull);
  });
}

class _FakeNetworkStatusController implements OfflineNetworkStatusController {
  OfflineNetworkStatus _status = OfflineNetworkStatus.online;
  final StreamController<OfflineNetworkStatus> _statusChanges =
      StreamController<OfflineNetworkStatus>.broadcast(sync: true);

  @override
  OfflineNetworkStatus get status => _status;

  @override
  Stream<OfflineNetworkStatus> get statusChanges => _statusChanges.stream;

  @override
  void markOffline() => _update(OfflineNetworkStatus.offline);

  @override
  void markChecking() => _update(OfflineNetworkStatus.checking);

  @override
  void markOnline() => _update(OfflineNetworkStatus.online);

  void _update(OfflineNetworkStatus status) {
    _status = status;
    _statusChanges.add(status);
  }

  Future<void> close() => _statusChanges.close();
}
