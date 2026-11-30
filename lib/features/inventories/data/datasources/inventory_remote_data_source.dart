// Dart imports:
import 'dart:convert';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:http/http.dart' as http;

// Project imports:
import 'package:kawula_pos/features/inventories/data/models/inventory_models.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class InventoryRemoteDataSource extends BaseRemoteDataSource {
  InventoryRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<InventoryItemModel>> getInventories() async {
    final response = await _get('inventories');
    final decoded = decodeResponse(
      response,
      invalidResponseMessage: 'Respons server inventori tidak valid.',
      trimEmptyBody: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! List) {
      throw const ApiException('Respons daftar bahan inventori tidak valid.');
    }
    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data bahan inventori tidak valid.');
          }
          return InventoryItemModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<void> saveInventory({
    String? inventoryId,
    required String name,
    required num? stock,
    required String unitId,
    required String category,
    required String description,
    required num buyPrice,
    required num baseStock,
    required num minStock,
    required num? maxStock,
    required bool isActive,
  }) async {
    final payload = <String, Object?>{
      'name': name,
      'unit_id': unitId,
      'category': category,
      'description': description,
      'buy_price': buyPrice,
      'base_stock': baseStock,
      'min_stock': minStock,
      'max_stock': maxStock,
      'is_active': isActive,
    };
    if (inventoryId == null && stock != null) payload['stock'] = stock;
    final response = await _send(
      inventoryId == null ? 'POST' : 'PATCH',
      inventoryId == null ? 'inventories' : 'inventories/$inventoryId',
      body: jsonEncode(payload),
    );
    decodeResponse(
      response,
      invalidResponseMessage: 'Respons server inventori tidak valid.',
      trimEmptyBody: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  Future<void> deleteInventory(String inventoryId) async {
    final response = await _send('DELETE', 'inventories/$inventoryId');
    decodeResponse(
      response,
      invalidResponseMessage: 'Respons server inventori tidak valid.',
      trimEmptyBody: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  Future<void> adjustStock({
    required String inventoryId,
    required String type,
    required num quantity,
    required String notes,
  }) async {
    final response = await _send(
      'POST',
      'inventories/$inventoryId/adjust',
      body: jsonEncode({'type': type, 'quantity': quantity, 'notes': notes}),
    );
    decodeResponse(
      response,
      invalidResponseMessage: 'Respons server inventori tidak valid.',
      trimEmptyBody: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  Future<List<InventoryMutationModel>> getMutations(String inventoryId) async {
    final response = await _get('inventories/$inventoryId/mutations');
    final decoded = decodeResponse(
      response,
      invalidResponseMessage: 'Respons server inventori tidak valid.',
      trimEmptyBody: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! List) {
      throw const ApiException('Respons riwayat stok tidak valid.');
    }
    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data mutasi stok tidak valid.');
          }
          return InventoryMutationModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<http.Response> _send(
    String method,
    String path, {
    String? body,
  }) async {
    final uri = apiUri(path);
    try {
      final headers = await authorizedHeaders(includeContentType: true);
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = body;
      final response = await http.Response.fromStream(
        await client.send(request),
      );
      if (kDebugMode) {
        debugPrint(
          '[Inventory API] $method $uri -> ${response.statusCode}'
          '${_responseMessage(response)}',
        );
      }
      return response;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[Inventory API] $method $uri failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      rethrow;
    }
  }

  Future<http.Response> _get(String path) async {
    final uri = apiUri(path);
    try {
      final headers = await authorizedHeaders();
      final response = await client.get(uri, headers: headers);
      if (kDebugMode) {
        debugPrint(
          '[Inventory API] GET $uri '
          '(Bearer header: ${headers['Authorization']?.startsWith('Bearer ') == true}) '
          '-> ${response.statusCode}${_responseMessage(response)}',
        );
      }
      return response;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[Inventory API] GET $uri failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      rethrow;
    }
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
