// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/tables/data/models/managed_table_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class TablesRemoteDataSource extends BaseRemoteDataSource {
  const TablesRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<ManagedTableModel>> getTables() async {
    final response = await client.get(
      apiUri('tables'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! List) {
      throw const ApiException('Respons daftar meja tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data meja dari server tidak valid.');
          }
          return ManagedTableModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<ManagedTableModel> saveTable({
    String? tableId,
    required String name,
    required String areaId,
    required int capacity,
    required String status,
    required bool isActive,
  }) async {
    final payload = <String, Object>{
      'name': name.trim(),
      'area_id': areaId,
      'capacity': capacity,
      'status': status,
      'is_active': isActive,
    };
    final uri = apiUri(tableId == null ? 'tables' : 'tables/$tableId');
    final headers = await authorizedHeaders(includeContentType: true);
    final response = tableId == null
        ? await client.post(uri, headers: headers, body: jsonEncode(payload))
        : await client.patch(uri, headers: headers, body: jsonEncode(payload));
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server meja tidak valid.');
    }
    return ManagedTableModel.fromJson(body);
  }

  Future<void> deleteTable(String tableId) async {
    final response = await client.delete(
      apiUri('tables/$tableId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }
}
