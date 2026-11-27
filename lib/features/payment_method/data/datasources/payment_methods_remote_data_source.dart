// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/payment_method/data/models/payment_method_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class PaymentMethodsRemoteDataSource extends BaseRemoteDataSource {
  const PaymentMethodsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    final response = await client.get(
      apiUri('payment-methods'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! List) {
      throw const ApiException('Respons daftar metode pembayaran tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException(
              'Data metode pembayaran dari server tidak valid.',
            );
          }
          return PaymentMethodModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<PaymentMethodModel> getPaymentMethod(String paymentMethodId) async {
    final response = await client.get(
      apiUri('payment-methods/$paymentMethodId'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons detail metode pembayaran tidak valid.');
    }
    return PaymentMethodModel.fromJson(body);
  }

  Future<PaymentMethodModel> savePaymentMethod({
    String? paymentMethodId,
    required String? code,
    required String name,
    required String description,
    required bool isActive,
  }) async {
    if (paymentMethodId == null && (code == null || code.trim().length < 2)) {
      throw const ApiException('Kode metode pembayaran minimal 2 karakter.');
    }
    final payload = <String, Object?>{
      'name': name.trim(),
      'description': description.trim(),
      'is_active': isActive,
      if (paymentMethodId == null) 'code': code?.trim().toUpperCase(),
    };
    final headers = await authorizedHeaders(includeContentType: true);
    final response = paymentMethodId == null
        ? await client.post(
            apiUri('payment-methods'),
            headers: headers,
            body: jsonEncode(payload),
          )
        : await client.patch(
            apiUri('payment-methods/$paymentMethodId'),
            headers: headers,
            body: jsonEncode(payload),
          );
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server metode pembayaran tidak valid.');
    }
    return PaymentMethodModel.fromJson(body);
  }

  Future<void> deletePaymentMethod(String paymentMethodId) async {
    final response = await client.delete(
      apiUri('payment-methods/$paymentMethodId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }
}
