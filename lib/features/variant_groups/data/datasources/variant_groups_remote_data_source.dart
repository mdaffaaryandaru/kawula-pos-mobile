// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/variant_groups/data/models/variant_group_models.dart';
import 'package:kawula_pos/features/variant_groups/domain/entities/variant_group_definition.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class VariantGroupsRemoteDataSource extends BaseRemoteDataSource {
  VariantGroupsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<VariantGroupDefinitionModel>> getVariantGroupDefinitions() async {
    final response = await client.get(
      apiUri('variant-groups'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(
      response,
      errorPrefix: 'GET /api/variant-groups',
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons daftar grup varian tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException(
              'Data grup varian dari server tidak valid.',
            );
          }
          return VariantGroupDefinitionModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<List<VariantRecipeReferenceModel>>
  getVariantRecipeInventoryReferences() async {
    final response = await client.get(
      apiUri('inventories'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(
      response,
      errorPrefix: 'GET /api/inventories',
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons referensi bahan varian tidak valid.');
    }
    final inventories = body
        .whereType<Map<String, dynamic>>()
        .map(VariantRecipeReferenceModel.fromJson)
        .toList(growable: false);
    if (inventories.length != body.length) {
      throw const ApiException('Data referensi bahan dari server tidak valid.');
    }
    return inventories;
  }

  Future<VariantGroupDefinitionModel> saveVariantGroup({
    String? groupId,
    required String name,
    required bool isRequired,
    required int minSelection,
    required int maxSelection,
    required List<VariantOptionDefinition> options,
  }) async {
    final payload = <String, Object>{
      'name': name.trim(),
      'is_required': isRequired,
      'min_selection': minSelection,
      'max_selection': maxSelection,
      'options': options
          .map(
            (option) => {
              'name': option.name.trim(),
              'price_adjustment': option.priceAdjustment,
              if (option.recipes.isNotEmpty)
                'recipes': option.recipes
                    .map(
                      (recipe) => {
                        'inventory_id': recipe.inventoryId,
                        'quantity': recipe.quantity,
                        'unit_id': recipe.unitId,
                        'conversion_factor': recipe.conversionFactor,
                      },
                    )
                    .toList(growable: false),
            },
          )
          .toList(growable: false),
    };
    final uri = apiUri(
      groupId == null ? 'variant-groups' : 'variant-groups/$groupId',
    );
    final headers = await authorizedHeaders(includeContentType: true);
    final response = groupId == null
        ? await client.post(uri, headers: headers, body: jsonEncode(payload))
        : await client.patch(uri, headers: headers, body: jsonEncode(payload));
    final body = decodeResponse(
      response,
      errorPrefix: '${groupId == null ? 'POST' : 'PATCH'} /api/variant-groups',
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server tidak valid.');
    }
    return VariantGroupDefinitionModel.fromJson(body);
  }

  Future<void> deleteVariantGroup(String groupId) async {
    final response = await client.delete(
      apiUri('variant-groups/$groupId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(
      response,
      errorPrefix: 'DELETE /api/variant-groups/$groupId',
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }
}
