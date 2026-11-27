// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/membership_programs/data/models/membership_program_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class MembershipProgramsRemoteDataSource extends BaseRemoteDataSource {
  MembershipProgramsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<MembershipProgramModel> getCurrentProgram() async {
    final response = await client.get(
      apiUri('membership-programs/current'),
      headers: await authorizedHeaders(),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Respons program membership tidak valid.');
    }
    return MembershipProgramModel.fromJson(decoded);
  }

  Future<MembershipProgramModel> updateCurrentProgram({
    required int targetVisits,
    required String rewardType,
    required String? rewardId,
    required bool isActive,
  }) async {
    final response = await client.patch(
      apiUri('membership-programs'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({
        'target_visits': targetVisits,
        'reward_type': rewardType,
        'reward_product_id': rewardType == 'product' ? rewardId : null,
        'reward_discount_id': rewardType == 'discount' ? rewardId : null,
        'is_active': isActive,
      }),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        'Respons server program membership tidak valid.',
      );
    }
    return MembershipProgramModel.fromJson(decoded);
  }

}
