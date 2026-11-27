// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/balances/data/models/balance_models.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class BalancesRemoteDataSource extends BaseRemoteDataSource {
  const BalancesRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<BalanceAccountModel>> getBalances() async {
    final body = decodeResponse(
      await client.get(apiUri('balances'), headers: await authorizedHeaders()),
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons daftar saldo tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data saldo dari server tidak valid.');
          }
          return BalanceAccountModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<List<BalanceHistoryEntryModel>> getHistory() async {
    final body = decodeResponse(
      await client.get(
        apiUri('balances/history'),
        headers: await authorizedHeaders(),
      ),
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons riwayat saldo tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException(
              'Data riwayat saldo dari server tidak valid.',
            );
          }
          return BalanceHistoryEntryModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<void> recordExpense({
    required String paymentMethod,
    required num amount,
    required String notes,
  }) async {
    decodeResponse(
      await client.post(
        apiUri('balances/expense'),
        headers: await authorizedHeaders(includeContentType: true),
        body: jsonEncode({
          'payment_method': paymentMethod,
          'amount': amount,
          'notes': notes.trim(),
        }),
      ),
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  Future<void> adjustBalance({
    required String paymentMethod,
    required num actualBalance,
    required String notes,
  }) async {
    decodeResponse(
      await client.post(
        apiUri('balances/adjust'),
        headers: await authorizedHeaders(includeContentType: true),
        body: jsonEncode({
          'payment_method': paymentMethod,
          'actual_balance': actualBalance,
          'notes': notes.trim(),
        }),
      ),
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }
}
