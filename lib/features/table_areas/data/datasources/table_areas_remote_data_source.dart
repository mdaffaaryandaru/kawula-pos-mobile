// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/table_areas/data/models/table_area_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class TableAreasRemoteDataSource extends BaseRemoteDataSource {
  const TableAreasRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<TableAreaModel>> getTableAreas() async {
    final response = await client.get(
      apiUri('table-areas'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! List) {
      throw const ApiException('Respons daftar area tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data area dari server tidak valid.');
          }
          return TableAreaModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<TableAreaModel> saveTableArea({
    String? areaId,
    required String name,
    required String outletId,
    required String description,
    required bool isActive,
  }) async {
    final payload = <String, Object>{
      'name': name.trim(),
      'outlet_id': outletId,
      'description': description.trim(),
      'is_active': isActive,
    };
    final uri = apiUri(areaId == null ? 'table-areas' : 'table-areas/$areaId');
    final headers = await authorizedHeaders(includeContentType: true);
    final response = areaId == null
        ? await client.post(uri, headers: headers, body: jsonEncode(payload))
        : await client.patch(uri, headers: headers, body: jsonEncode(payload));
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server area tidak valid.');
    }
    return TableAreaModel.fromJson(body);
  }

  Future<void> deleteTableArea(String areaId) async {
    final response = await client.delete(
      apiUri('table-areas/$areaId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }
}
