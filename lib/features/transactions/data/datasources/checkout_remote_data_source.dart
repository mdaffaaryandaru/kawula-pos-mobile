// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/members/data/datasources/members_remote_data_source.dart';
import 'package:kawula_pos/features/members/domain/entities/member.dart';
import 'package:kawula_pos/features/members/domain/entities/member_reward_claim.dart';
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/transactions/data/models/checkout_models.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class CheckoutRemoteDataSource extends BaseRemoteDataSource {
  CheckoutRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken, {
    required this.membersRemoteDataSource,
  });

  final MembersRemoteDataSource membersRemoteDataSource;

  Future<List<Member>> searchMembers(String search) =>
      membersRemoteDataSource.searchMembers(search);

  Future<MemberRewardClaim> claimMemberReward(String memberId) =>
      membersRemoteDataSource.claimReward(memberId);

  Future<List<CheckoutPaymentMethodModel>> getPaymentMethods() async {
    final response = await client.get(
      apiUri('payment-methods'),
      headers: await authorizedHeaders(includeContentType: true),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! List) {
      throw const ApiException('Respons metode pembayaran tidak valid.');
    }
    final methods = <CheckoutPaymentMethodModel>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('Data metode pembayaran tidak valid.');
      }
      if (item['is_active'] == false) continue;
      methods.add(CheckoutPaymentMethodModel.fromJson(item));
    }
    return methods;
  }

  Future<CheckoutSettingsModel> getSettings() async {
    final response = await client.get(
      apiUri('store-settings'),
      headers: await authorizedHeaders(includeContentType: true),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons pengaturan toko tidak valid.');
    }
    return CheckoutSettingsModel.fromJson(decoded);
  }

  Future<List<TransactionRecordModel>> getTransactions() async {
    final response = await client.get(
      apiUri('transactions'),
      headers: await authorizedHeaders(includeContentType: true),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! List) {
      throw const ApiException('Respons riwayat transaksi tidak valid.');
    }
    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException(
              'Data transaksi pada riwayat tidak valid.',
            );
          }
          return TransactionRecordModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<TransactionRecordModel> getTransaction(String transactionId) async {
    final response = await client.get(
      apiUri('transactions/$transactionId'),
      headers: await authorizedHeaders(includeContentType: true),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons detail transaksi tidak valid.');
    }
    return TransactionRecordModel.fromJson(decoded);
  }

  Future<TransactionRecordModel> cancelTransaction({
    required String transactionId,
    required String reason,
  }) async {
    final response = await client.patch(
      apiUri('transactions/$transactionId/cancel'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({'reason': reason}),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons pembatalan transaksi tidak valid.');
    }
    return TransactionRecordModel.fromJson(decoded);
  }

  Future<TransactionRecordModel> refundTransaction({
    required String transactionId,
    required String pin,
    required String reason,
  }) async {
    final response = await client.post(
      apiUri('transactions/$transactionId/refund'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({'pin': pin, 'reason': reason}),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons refund transaksi tidak valid.');
    }
    return TransactionRecordModel.fromJson(decoded);
  }

  Future<CheckoutResultModel> payPendingTransaction({
    required String transactionId,
    required String paymentMethod,
    required num paidAmount,
    required String pin,
  }) async {
    final response = await client.patch(
      apiUri('transactions/$transactionId/pay'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({
        'payment_method': paymentMethod,
        'paid_amount': paidAmount,
        'pin': pin,
      }),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons pelunasan transaksi tidak valid.');
    }
    return CheckoutResultModel.fromJson(decoded);
  }

  Future<CheckoutResultModel> createTransaction({
    required String outletId,
    required List<CartItem> items,
    required num estimatedTotal,
    required num serviceCharge,
    required String paymentMethod,
    required num paidAmount,
    required String? pin,
    required bool openBill,
    String? memberId,
    String? tableNumber,
    String? notes,
  }) async {
    final transactionNotes = notes?.trim();
    final body = <String, Object>{
      'outlet_id': outletId,
      'items': items
          .map(
            (item) => {
              'product_id': item.product.id,
              'quantity': item.quantity,
              'selected_variants': item.selectedVariants
                  .map(
                    (variant) => {
                      'group_name': variant.groupName,
                      'option_name': variant.optionName,
                      if (variant.optionId != null)
                        'option_id': variant.optionId!,
                    },
                  )
                  .toList(),
              if (item.notes.trim().isNotEmpty) 'notes': item.notes.trim(),
            },
          )
          .toList(),
      'total_amount': estimatedTotal.round(),
      'service_charge': serviceCharge,
      'payment_method': openBill ? 'OPEN_BILL' : paymentMethod,
      if (memberId != null && memberId.isNotEmpty) 'member_id': memberId,
      if (tableNumber != null && tableNumber.trim().isNotEmpty)
        'table_number': tableNumber.trim(),
      if (transactionNotes != null && transactionNotes.isNotEmpty)
        'notes': transactionNotes,
      if (openBill) 'status': 'pending',
      if (!openBill) 'paid_amount': paidAmount,
      if (!openBill && pin != null) 'pin': pin,
    };
    final response = await client.post(
      apiUri('transactions'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode(body),
    );
    final decoded = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons transaksi tidak valid.');
    }
    return CheckoutResultModel.fromJson(decoded);
  }

}
