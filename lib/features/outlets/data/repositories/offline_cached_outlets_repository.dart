import 'dart:convert';

import 'package:kawula_pos/features/offline/data/cache/offline_master_data_cache.dart';
import 'package:kawula_pos/features/offline/data/cache/run_with_network_cache.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/outlets/data/models/outlet_model.dart';
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';
import 'package:kawula_pos/features/outlets/domain/repositories/outlets_repository.dart';

class OfflineCachedOutletsRepository implements OutletsRepository {
  const OfflineCachedOutletsRepository(
    this._delegate,
    this._cache, {
    this.salesModeController,
  });

  final OutletsRepository _delegate;
  final OfflineMasterDataCache _cache;
  final OfflineSalesModeController? salesModeController;

  @override
  Future<List<Outlet>> getOutlets() => runWithNetworkCache(
    request: () async {
      final outlets = await _delegate.getOutlets();
      if (_cache.isUserRoleScoped) {
        await _cache.saveShared(
          cacheType: 'offline_sales_outlets',
          dataKey: 'all',
          payload: outlets
              .map(
                (outlet) => {
                  '_id': outlet.id,
                  'name': outlet.name,
                  'code': outlet.code,
                  'address': outlet.address,
                  'phone': outlet.phone,
                  'is_active': outlet.isActive,
                },
              )
              .toList(growable: false),
        );
      }
      return outlets;
    },
    readCache: () async {
      final cached = await _cache.readShared(
        cacheType: 'offline_sales_outlets',
        dataKey: 'all',
      );
      if (cached == null) return null;
      final decoded = jsonDecode(jsonEncode(cached));
      if (decoded is! List) {
        throw const FormatException('Cache daftar outlet tidak valid.');
      }
      return decoded
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Data outlet pada cache tidak valid.');
            }
            return OutletModel.fromJson(item);
          })
          .toList(growable: false);
    },
    skipRequest: _cache.shouldUseOfflineSalesData(salesModeController),
    onNetworkFailure: _cache.markOffline,
    onRequestSuccess: _cache.markOnline,
  );

  @override
  Future<Outlet> saveOutlet({
    String? outletId,
    required String name,
    required String code,
    required String address,
    required String phone,
    required bool isActive,
  }) => _delegate.saveOutlet(
    outletId: outletId,
    name: name,
    code: code,
    address: address,
    phone: phone,
    isActive: isActive,
  );

  @override
  Future<void> deleteOutlet(String outletId) =>
      _delegate.deleteOutlet(outletId);
}
