// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/auth/data/models/auth_user_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class UsersRemoteDataSource extends BaseRemoteDataSource {
  UsersRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<AuthUserModel>> getUsers() async {
    final response = await client.get(
      apiUri('users'),
      headers: await authorizedHeaders(includeContentType: true),
    );
    final decoded = decodeResponse(response, allowEmptySuccess: false,
      allowErrorMessageLists: true, emptyErrorMessageUsesFallback: true);
    if (decoded is! List) {
      throw const ApiException('Respons daftar pengguna tidak valid.');
    }
    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data pengguna tidak valid.');
          }
          return AuthUserModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<AuthUserModel> updatePin({
    required String userId,
    required String pin,
  }) async {
    final response = await client.patch(
      apiUri('users/$userId'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({'pin': pin}),
    );
    final decoded = decodeResponse(response, allowEmptySuccess: false,
      allowErrorMessageLists: true, emptyErrorMessageUsesFallback: true);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons pengguna tidak valid.');
    }
    return AuthUserModel.fromJson(decoded);
  }

  Future<AuthUserModel> saveUser({
    String? userId,
    required String name,
    required String email,
    required String password,
    required String pin,
    required String role,
  }) async {
    final payload = <String, String>{
      'name': name,
      'email': email,
      'role': role,
      if (password.isNotEmpty) 'password': password,
      if (pin.isNotEmpty) 'pin': pin,
    };
    final response = userId == null
        ? await client.post(
            apiUri('users'),
            headers: await authorizedHeaders(includeContentType: true),
            body: jsonEncode(payload),
          )
        : await client.patch(
            apiUri('users/$userId'),
            headers: await authorizedHeaders(includeContentType: true),
            body: jsonEncode(payload),
          );
    final decoded = decodeResponse(response, allowEmptySuccess: false,
      allowErrorMessageLists: true, emptyErrorMessageUsesFallback: true);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons pengguna tidak valid.');
    }
    return AuthUserModel.fromJson(decoded);
  }

  Future<void> deleteUser(String userId) async {
    final response = await client.delete(
      apiUri('users/$userId'),
      headers: await authorizedHeaders(includeContentType: true),
    );
    decodeResponse(response, allowEmptySuccess: false,
      allowErrorMessageLists: true, emptyErrorMessageUsesFallback: true);
  }
}
