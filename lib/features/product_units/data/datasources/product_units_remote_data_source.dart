// Dart imports:
import 'dart:convert';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:http/http.dart' as http;

// Project imports:
import 'package:kawula_pos/features/product_units/data/models/product_unit_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class ProductUnitsRemoteDataSource extends BaseRemoteDataSource {
  ProductUnitsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<ProductUnitModel>> getProductUnits() async {
    final uri = apiUri('product-units');
    try {
      final headers = await authorizedHeaders();
      final response = await client.get(uri, headers: headers);
      if (kDebugMode) {
        debugPrint(
          '[Product Units API] GET $uri '
          '(****** ${headers['Authorization']?.startsWith('Bearer ') == true}) '
          '-> ${response.statusCode}${_responseMessage(response)}',
        );
      }
      final decoded = decodeResponse(
        response,
        invalidResponseMessage: 'Respons server satuan tidak valid.',
        allowEmptySuccess: false,
        allowErrorMessageLists: true,
        emptyErrorMessageUsesFallback: true,
      );
      if (decoded is! List) {
        throw const ApiException('Respons daftar satuan tidak valid.');
      }
      return decoded
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const ApiException('Data satuan inventori tidak valid.');
            }
            return ProductUnitModel.fromJson(item);
          })
          .toList(growable: false);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[Product Units API] GET $uri failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      rethrow;
    }
  }

  Future<ProductUnitModel> saveProductUnit({
    String? unitId,
    required String name,
    required String abbreviation,
    required String description,
    required bool isActive,
  }) async {
    final uri = apiUri(
      unitId == null ? 'product-units' : 'product-units/$unitId',
    );
    final method = unitId == null ? 'POST' : 'PATCH';
    final payload = jsonEncode({
      'name': name,
      'abbreviation': abbreviation,
      'description': description,
      'is_active': isActive,
    });
    final headers = await authorizedHeaders(includeContentType: true);
    late final http.Response response;
    if (unitId == null) {
      response = await client.post(uri, headers: headers, body: payload);
    } else {
      response = await client.patch(uri, headers: headers, body: payload);
    }
    if (kDebugMode) {
      debugPrint(
        '[Product Units API] $method $uri -> ${response.statusCode}'
        '${_responseMessage(response)}',
      );
    }
    final decoded = decodeResponse(
      response,
      invalidResponseMessage: 'Respons server satuan tidak valid.',
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons satuan tidak valid.');
    }
    return ProductUnitModel.fromJson(decoded);
  }

  Future<void> deleteProductUnit(String unitId) async {
    final uri = apiUri('product-units/$unitId');
    final response = await client.delete(
      uri,
      headers: await authorizedHeaders(),
    );
    if (kDebugMode) {
      debugPrint(
        '[Product Units API] DELETE $uri -> ${response.statusCode}'
        '${_responseMessage(response)}',
      );
    }
    decodeResponse(
      response,
      invalidResponseMessage: 'Respons server satuan tidak valid.',
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  String _responseMessage(http.Response response) {
    if (response.statusCode < 400) return '';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        return ' — ${decoded['message']}';
      }
    } on FormatException {
      return '';
    }
    return '';
  }
}
