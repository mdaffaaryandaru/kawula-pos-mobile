import 'dart:async';
import 'dart:convert';

import 'package:kawula_pos/features/auth/domain/entities/user_role.dart';
import 'package:kawula_pos/features/offline/data/database/app_database.dart';
import 'package:kawula_pos/features/offline/data/database/daos/cached_records_dao.dart';
import 'package:kawula_pos/features/offline/domain/policies/offline_sales_policy.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_cache_status.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';

class OfflineMasterDataCache implements OfflineNetworkStatusController {
  OfflineMasterDataCache(this._dao, [this._userId, this._outletId, this._role])
    : _connectivityState = _OfflineCacheConnectivityState();

  const OfflineMasterDataCache.disabled()
    : _dao = null,
      _userId = null,
      _outletId = null,
      _role = null,
      _connectivityState = null;

  final CachedRecordsDao? _dao;
  final String? _userId;
  final String? _outletId;
  final String? _role;
  final _OfflineCacheConnectivityState? _connectivityState;

  String? get userId => _userId;
  String? get outletId => _outletId;
  String? get role => _role;
  @override
  OfflineNetworkStatus get status =>
      _connectivityState?.currentStatus ?? OfflineNetworkStatus.online;
  @override
  Stream<OfflineNetworkStatus> get statusChanges =>
      _connectivityState?.statusChanges ?? const Stream.empty();
  OfflineNetworkStatus get networkStatus => status;
  bool get isOfflineKnown => networkStatus == OfflineNetworkStatus.offline;
  bool get shouldUseOfflineData => networkStatus != OfflineNetworkStatus.online;
  bool shouldUseOfflineSalesData([OfflineSalesModeController? controller]) =>
      controller?.mode == OfflineSalesMode.forceOffline || shouldUseOfflineData;

  @override
  void markOffline() {
    _connectivityState?.update(OfflineNetworkStatus.offline);
  }

  @override
  void markChecking() {
    _connectivityState?.update(OfflineNetworkStatus.checking);
  }

  @override
  void markOnline() {
    _connectivityState?.update(OfflineNetworkStatus.online);
  }

  OfflineMasterDataCache? forRole({
    required String role,
    required String userId,
    required String? outletId,
  }) {
    final dao = _dao;
    if (dao == null ||
        !canUseOfflineSales(UserRole.fromApiValue(role)) ||
        userId.trim().isEmpty ||
        outletId == null ||
        outletId.trim().isEmpty) {
      return null;
    }
    final scopedCache = OfflineMasterDataCache._(
      dao,
      userId,
      outletId,
      role,
      _connectivityState!,
    );
    return scopedCache;
  }

  bool get isScoped => _userId != null && _outletId != null && _role != null;
  bool get isUserRoleScoped => _userId != null && _role != null;

  OfflineMasterDataCache? forOutlet(String outletId) {
    final dao = _dao;
    final userId = _userId;
    final role = _role;
    final connectivityState = _connectivityState;
    if (dao == null ||
        userId == null ||
        role == null ||
        connectivityState == null ||
        outletId.trim().isEmpty) {
      return null;
    }
    return OfflineMasterDataCache._(
      dao,
      userId,
      outletId,
      role,
      connectivityState,
    );
  }

  Future<void> saveShared({
    required String cacheType,
    required String dataKey,
    required Object? payload,
  }) async {
    final dao = _dao;
    final userId = _userId;
    final role = _role;
    if (dao == null || userId == null || role == null) {
      throw StateError('Cache master data harus dibatasi ke akun dan role.');
    }
    await dao.saveCache(
      cacheType: cacheType,
      cacheKey: jsonEncode([userId, role, 'global', dataKey]),
      payload: payload,
    );
  }

  Future<Object?> readShared({
    required String cacheType,
    required String dataKey,
  }) async {
    final record = await readSharedRecord(
      cacheType: cacheType,
      dataKey: dataKey,
    );
    return record == null ? null : jsonDecode(record.payloadJson);
  }

  Future<CachedRecord?> readSharedRecord({
    required String cacheType,
    required String dataKey,
  }) async {
    final dao = _dao;
    final userId = _userId;
    final role = _role;
    if (dao == null || userId == null || role == null) return null;
    return dao.getCache(
      cacheType,
      jsonEncode([userId, role, 'global', dataKey]),
    );
  }

  Future<OfflineSalesCacheStatus> getOfflineSalesCacheStatus() async {
    if (!isUserRoleScoped) {
      return const OfflineSalesCacheStatus(isReady: false);
    }
    const requiredEntries = <(String, String)>[
      ('offline_sales_outlets', 'all'),
      ('catalog_products', 'all'),
      ('catalog_categories', 'all'),
      ('checkout_payment_methods', 'active'),
      ('checkout_settings', 'store'),
    ];
    final records = await Future.wait(
      requiredEntries.map(
        (entry) => readSharedRecord(cacheType: entry.$1, dataKey: entry.$2),
      ),
    );
    final ready = records.every((record) => record != null);
    if (!ready) return const OfflineSalesCacheStatus(isReady: false);
    final lastUpdatedAt = records
        .map((record) => record!.updatedAt)
        .reduce(
          (oldest, updatedAt) =>
              updatedAt.isBefore(oldest) ? updatedAt : oldest,
        );
    return OfflineSalesCacheStatus(isReady: true, lastUpdatedAt: lastUpdatedAt);
  }

  Future<void> saveOfflineSalesProfile({
    required String userId,
    required String role,
    required Object? payload,
  }) async {
    if (!canUseOfflineSales(UserRole.fromApiValue(role)) ||
        userId.trim().isEmpty) {
      throw ArgumentError(
        'Snapshot sesi tidak memiliki role Offline Sales yang valid.',
      );
    }
    if (payload is! Map<String, dynamic> ||
        payload['id'] != userId ||
        payload['role'] != role) {
      throw ArgumentError('Profil cache tidak sesuai dengan pemilik sesi.');
    }
    final dao = _requireDao();
    final otherRole = UserRole.fromApiValue(role) == UserRole.admin
        ? UserRole.cashier.apiValue
        : UserRole.admin.apiValue;
    await dao.deleteCache(
      'offline_sales_session_profile',
      jsonEncode([userId, otherRole]),
    );
    await dao.saveCache(
      cacheType: 'offline_sales_session_profile',
      cacheKey: jsonEncode([userId, role]),
      payload: payload,
    );
  }

  Future<Object?> readOfflineSalesProfile(String userId, {String? role}) async {
    if (userId.trim().isEmpty) return null;
    final cacheRole = role ?? _role;
    if (cacheRole != null &&
        !canUseOfflineSales(UserRole.fromApiValue(cacheRole))) {
      return null;
    }
    final dao = _requireDao();
    final record = cacheRole == null
        ? await dao.getCache(
                'offline_sales_session_profile',
                jsonEncode([userId, UserRole.admin.apiValue]),
              ) ??
              await dao.getCache(
                'offline_sales_session_profile',
                jsonEncode([userId, UserRole.cashier.apiValue]),
              )
        : await dao.getCache(
            'offline_sales_session_profile',
            jsonEncode([userId, cacheRole]),
          );
    final legacyRecord =
        record ??
        (cacheRole == null ||
                UserRole.fromApiValue(cacheRole) == UserRole.cashier
            ? await dao.getCache('cashier_session_profile', userId)
            : null);
    if (legacyRecord == null) return null;
    final payload = jsonDecode(legacyRecord.payloadJson);
    if (payload is! Map<String, dynamic> ||
        payload['id'] != userId ||
        payload['role'] is! String ||
        !canUseOfflineSales(UserRole.fromApiValue(payload['role'] as String)) ||
        (cacheRole != null && payload['role'] != cacheRole)) {
      return null;
    }
    return payload;
  }

  Future<void> saveOfflineSalesShiftSnapshot({
    required String userId,
    required String outletId,
    required String status,
    required DateTime verifiedAt,
    String? role,
    required Object? shift,
  }) async {
    final cacheRole = role ?? _role ?? UserRole.cashier.apiValue;
    if (!canUseOfflineSales(UserRole.fromApiValue(cacheRole)) ||
        userId.trim().isEmpty ||
        outletId.trim().isEmpty) {
      throw ArgumentError('Snapshot shift harus memiliki akun dan outlet.');
    }
    if (shift is! Map<String, dynamic> || shift['status'] != status) {
      throw ArgumentError('Snapshot shift tidak cocok dengan status terakhir.');
    }
    await _requireDao().saveCache(
      cacheType: 'cashier_session_shift',
      cacheKey: jsonEncode([userId, cacheRole]),
      payload: {
        'user_id': userId,
        'outlet_id': outletId,
        'role': cacheRole,
        'status': status,
        'verified_at': verifiedAt.toIso8601String(),
        'shift': shift,
      },
      updatedAt: verifiedAt,
    );
  }

  Future<Map<String, dynamic>?> readOfflineSalesShiftSnapshot(
    String userId, {
    String? role,
  }) async {
    if (userId.trim().isEmpty) return null;
    final cacheRole = role ?? _role;
    if (cacheRole != null &&
        !canUseOfflineSales(UserRole.fromApiValue(cacheRole))) {
      return null;
    }
    final dao = _requireDao();
    final record = cacheRole == null
        ? await dao.getCache(
                'cashier_session_shift',
                jsonEncode([userId, UserRole.admin.apiValue]),
              ) ??
              await dao.getCache(
                'cashier_session_shift',
                jsonEncode([userId, UserRole.cashier.apiValue]),
              ) ??
              await dao.getCache('cashier_session_shift', userId)
        : await dao.getCache(
                'cashier_session_shift',
                jsonEncode([userId, cacheRole]),
              ) ??
              (UserRole.fromApiValue(cacheRole) == UserRole.cashier
                  ? await dao.getCache('cashier_session_shift', userId)
                  : null);
    if (record == null) return null;
    final payload = jsonDecode(record.payloadJson);
    if (payload is! Map<String, dynamic> ||
        payload['user_id'] != userId ||
        (cacheRole != null &&
            payload['role'] != cacheRole &&
            !(UserRole.fromApiValue(cacheRole) == UserRole.cashier &&
                payload['role'] == null)) ||
        payload['outlet_id'] is! String ||
        (payload['outlet_id'] as String).trim().isEmpty ||
        payload['status'] is! String ||
        payload['verified_at'] is! String ||
        payload['shift'] is! Map<String, dynamic>) {
      return null;
    }
    return payload;
  }

  Future<void> deleteOfflineSalesShiftSnapshot(
    String userId, {
    String? role,
  }) async {
    if (userId.trim().isEmpty) return;
    final dao = _requireDao();
    final cacheRole = role ?? _role;
    if (cacheRole != null) {
      await dao.deleteCache(
        'cashier_session_shift',
        jsonEncode([userId, cacheRole]),
      );
    }
    if (cacheRole == null ||
        UserRole.fromApiValue(cacheRole) == UserRole.cashier) {
      await dao.deleteCache('cashier_session_shift', userId);
    }
  }

  Future<void> save({
    required String cacheType,
    required String dataKey,
    required Object? payload,
  }) async {
    final userId = _userId;
    final outletId = _outletId;
    final role = _role;
    final dao = _dao;
    if (dao == null || userId == null || outletId == null || role == null) {
      throw StateError('Cache master data harus dibatasi ke akun dan outlet.');
    }

    await dao.saveCache(
      cacheType: cacheType,
      cacheKey: jsonEncode([userId, role, outletId, dataKey]),
      payload: payload,
    );
  }

  Future<Object?> read({
    required String cacheType,
    required String dataKey,
  }) async {
    final userId = _userId;
    final outletId = _outletId;
    final role = _role;
    final dao = _dao;
    if (dao == null || userId == null || outletId == null || role == null) {
      return null;
    }

    var record = await dao.getCache(
      cacheType,
      jsonEncode([userId, role, outletId, dataKey]),
    );
    if (record == null && UserRole.fromApiValue(role) == UserRole.cashier) {
      record = await dao.getCache(
        cacheType,
        jsonEncode([userId, outletId, dataKey]),
      );
    }
    return record == null ? null : jsonDecode(record.payloadJson);
  }

  Future<CachedRecord?> readRecord({
    required String cacheType,
    required String dataKey,
  }) async {
    final userId = _userId;
    final outletId = _outletId;
    final role = _role;
    final dao = _dao;
    if (dao == null || userId == null || outletId == null || role == null) {
      return null;
    }
    var record = await dao.getCache(
      cacheType,
      jsonEncode([userId, role, outletId, dataKey]),
    );
    if (record == null && UserRole.fromApiValue(role) == UserRole.cashier) {
      record = await dao.getCache(
        cacheType,
        jsonEncode([userId, outletId, dataKey]),
      );
    }
    return record;
  }

  OfflineMasterDataCache._(
    this._dao,
    this._userId,
    this._outletId,
    this._role,
    this._connectivityState,
  );

  CachedRecordsDao _requireDao() {
    final dao = _dao;
    if (dao == null) {
      throw StateError('Database cache offline tidak tersedia.');
    }
    return dao;
  }
}

class _OfflineCacheConnectivityState {
  final StreamController<OfflineNetworkStatus> _statusChanges =
      StreamController<OfflineNetworkStatus>.broadcast(sync: true);

  OfflineNetworkStatus currentStatus = OfflineNetworkStatus.online;

  Stream<OfflineNetworkStatus> get statusChanges => _statusChanges.stream;

  void update(OfflineNetworkStatus status) {
    if (status == currentStatus) return;
    currentStatus = status;
    _statusChanges.add(status);
  }
}
