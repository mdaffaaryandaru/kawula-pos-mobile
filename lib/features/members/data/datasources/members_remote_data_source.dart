// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:http/http.dart' as http;

// Project imports:
import 'package:kawula_pos/features/members/data/models/member_model.dart';
import 'package:kawula_pos/features/members/data/models/member_reward_claim_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class MembersRemoteDataSource extends BaseRemoteDataSource {
  MembersRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<MemberModel>> searchMembers(String search) =>
      getMembers(search: search);

  Future<List<MemberModel>> getMembers({String? search}) async {
    final uri = apiUri('members');
    final requestUri = search == null || search.isEmpty
        ? uri
        : uri.replace(queryParameters: {'search': search});
    final response = await client.get(
      requestUri,
      headers: await authorizedHeaders(),
    );
    final decoded = decodeResponse(response);
    if (decoded is! List) {
      throw const ApiException('Respons daftar member tidak valid.');
    }
    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data member dari server tidak valid.');
          }
          return MemberModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<MemberModel> createMember({
    required String name,
    required String phoneNumber,
    required String email,
  }) async {
    final response = await client.post(
      apiUri('members'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({
        'name': name.trim(),
        'phone_number': phoneNumber.trim(),
        'email': email.trim(),
      }),
    );
    return _memberFromResponse(response);
  }

  Future<MemberModel> updateMember({
    required String memberId,
    required String name,
    required String phoneNumber,
    required String email,
    required bool isActive,
  }) async {
    final response = await client.patch(
      apiUri('members/$memberId'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({
        'name': name.trim(),
        'phone_number': phoneNumber.trim(),
        'email': email.trim(),
        'is_active': isActive,
      }),
    );
    return _memberFromResponse(response);
  }

  Future<void> deleteMember(String memberId) async {
    final response = await client.delete(
      apiUri('members/$memberId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }

  Future<MemberRewardClaimModel> claimReward(String memberId) async {
    final response = await client.post(
      apiUri('members/$memberId/claim-reward'),
      headers: await authorizedHeaders(),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons klaim reward member tidak valid.');
    }
    return MemberRewardClaimModel.fromJson(decoded);
  }

  Future<MemberModel> _memberFromResponse(http.Response response) async {
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons server member tidak valid.');
    }
    return MemberModel.fromJson(decoded);
  }

}
