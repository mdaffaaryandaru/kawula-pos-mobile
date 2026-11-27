// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/outlets/data/models/outlet_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class OutletsRemoteDataSource extends BaseRemoteDataSource {
  const OutletsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<OutletModel>> getOutlets() async {
    final response = await client.get(
      apiUri('outlets'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! List) {
      throw const ApiException('Respons daftar outlet tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data outlet dari server tidak valid.');
          }
          return OutletModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<OutletModel> saveOutlet({
    String? outletId,
    required String name,
    required String code,
    required String address,
    required String phone,
    required bool isActive,
  }) async {
    final payload = <String, Object>{
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'address': address.trim(),
      'phone': phone.trim(),
      'is_active': isActive,
    };
    final uri = apiUri(outletId == null ? 'outlets' : 'outlets/$outletId');
    final headers = await authorizedHeaders(includeContentType: true);
    final response = outletId == null
        ? await client.post(uri, headers: headers, body: jsonEncode(payload))
        : await client.patch(uri, headers: headers, body: jsonEncode(payload));
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server outlet tidak valid.');
    }
    return OutletModel.fromJson(body);
  }

  Future<void> deleteOutlet(String outletId) async {
    final response = await client.delete(
      apiUri('outlets/$outletId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }
}
