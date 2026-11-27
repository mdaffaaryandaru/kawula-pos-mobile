// Dart imports:
import 'dart:convert';

// Package imports:
// Project imports:
import 'package:kawula_pos/features/auth/data/models/auth_user_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class AuthRemoteDataSource extends BaseRemoteDataSource {
  AuthRemoteDataSource(super.client, super.baseUrl);

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final response = await client.post(
      apiUri('auth/login'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    final body = decodeObjectResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    final token = body['access_token'];
    if (token is! String || token.isEmpty) {
      throw const ApiException('Respons login tidak berisi access token.');
    }
    return token;
  }

  Future<AuthUserModel> getProfile(String token) async {
    final response = await client.get(
      apiUri('auth/me'),
      headers: {'Authorization': 'Bearer $token'},
    );
    return AuthUserModel.fromJson(
      decodeObjectResponse(
        response,
        allowEmptySuccess: false,
        allowErrorMessageLists: true,
        emptyErrorMessageUsesFallback: true,
      ),
    );
  }
}
