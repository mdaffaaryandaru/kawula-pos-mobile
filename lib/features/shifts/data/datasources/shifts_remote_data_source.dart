// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:http/http.dart' as http;

// Project imports:
import 'package:kawula_pos/features/shifts/data/models/active_shift_model.dart';
import 'package:kawula_pos/features/shifts/domain/entities/admin_shift_detail.dart';
import 'package:kawula_pos/features/transactions/data/models/checkout_models.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class ShiftsRemoteDataSource extends BaseRemoteDataSource {
  ShiftsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<ActiveShiftModel?> getActive() async {
    final response = await client.get(
      apiUri('shifts/active'),
      headers: await authorizedHeaders(
        includeAccept: false,
        includeContentType: true,
      ),
    );
    final decoded = decodeResponse(
      response,
      invalidResponseMessage: 'Respons shift aktif tidak valid.',
      allowEmptySuccess: true,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (decoded == null) return null;
    if (decoded is Map<String, dynamic>) {
      return ActiveShiftModel.fromJson(decoded);
    }
    throw const ApiException('Respons shift aktif tidak valid.');
  }

  Future<List<ActiveShiftModel>> getShifts({String? status}) async {
    final uri = apiUri('shifts');
    final response = await client.get(
      status == null ? uri : uri.replace(queryParameters: {'status': status}),
      headers: await authorizedHeaders(
        includeAccept: false,
        includeContentType: true,
      ),
    );
    final body = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons daftar shift tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data shift dari server tidak valid.');
          }
          return ActiveShiftModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<AdminShiftDetail> getShiftDetail(String shiftId) async {
    final body = _decodeObject(
      await client.get(
        apiUri('shifts/$shiftId'),
        headers: await authorizedHeaders(
          includeAccept: false,
          includeContentType: true,
        ),
      ),
    );
    final shift = body['shift'];
    final transactions = body['transactions'];
    if (shift is! Map<String, dynamic> || transactions is! List) {
      throw const ApiException('Respons detail shift tidak valid.');
    }
    return AdminShiftDetail(
      shift: ActiveShiftModel.fromJson(shift),
      transactions: transactions
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const ApiException(
                'Data transaksi pada detail shift tidak valid.',
              );
            }
            return TransactionRecordModel.fromJson(item);
          })
          .toList(growable: false),
    );
  }

  Future<ActiveShiftModel> forceCloseShift({
    required String shiftId,
    required num actualCash,
    required String notes,
  }) async {
    final response = await client.post(
      apiUri('shifts/$shiftId/force-close'),
      headers: await authorizedHeaders(
        includeAccept: false,
        includeContentType: true,
      ),
      body: jsonEncode({
        'actual_cash': actualCash,
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
      }),
    );
    return ActiveShiftModel.fromJson(_decodeObject(response));
  }

  Future<CashAvailabilityModel> getCashAvailability() async {
    final response = await client.get(
      apiUri('balances/cash-availability'),
      headers: await authorizedHeaders(
        includeAccept: false,
        includeContentType: true,
      ),
    );
    return CashAvailabilityModel.fromJson(_decodeObject(response));
  }

  Future<void> openShift({
    required num startingCash,
    required String pin,
  }) async {
    final response = await client.post(
      apiUri('shifts/open'),
      headers: await authorizedHeaders(
        includeAccept: false,
        includeContentType: true,
      ),
      body: jsonEncode({'starting_cash': startingCash, 'pin': pin}),
    );
    _decodeObject(response);
  }

  Future<ActiveShiftModel> closeShift({
    required String shiftId,
    required num actualCash,
    String? pin,
    String? notes,
  }) async {
    final body = <String, Object>{
      'actual_cash': actualCash,
      if (pin != null && pin.isNotEmpty) 'pin': pin,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    final response = await client.post(
      apiUri('shifts/$shiftId/close'),
      headers: await authorizedHeaders(
        includeAccept: false,
        includeContentType: true,
      ),
      body: jsonEncode(body),
    );
    return ActiveShiftModel.fromJson(_decodeObject(response));
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    return decodeObjectResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }
}
