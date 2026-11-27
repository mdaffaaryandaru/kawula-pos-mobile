// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/discounts/data/models/discount_model.dart';
import 'package:kawula_pos/features/discounts/domain/entities/discount_definition.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class DiscountsRemoteDataSource extends BaseRemoteDataSource {
  const DiscountsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<DiscountModel>> getDiscounts() async {
    final response = await client.get(
      apiUri('discounts'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! List) {
      throw const ApiException('Respons daftar diskon tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data diskon dari server tidak valid.');
          }
          return DiscountModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<DiscountModel> saveDiscount({
    String? discountId,
    required String name,
    required DiscountType type,
    required num value,
    required String description,
    required bool isActive,
  }) async {
    final payload = <String, Object>{
      'name': name.trim(),
      'type': type.apiValue,
      'value': value,
      'description': description.trim(),
      'is_active': isActive,
    };
    final headers = await authorizedHeaders(includeContentType: true);
    final response = discountId == null
        ? await client.post(
            apiUri('discounts'),
            headers: headers,
            body: jsonEncode(payload),
          )
        : await client.patch(
            apiUri('discounts/$discountId'),
            headers: headers,
            body: jsonEncode(payload),
          );
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server diskon tidak valid.');
    }
    return DiscountModel.fromJson(body);
  }

  Future<void> deleteDiscount(String discountId) async {
    final response = await client.delete(
      apiUri('discounts/$discountId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }
}
