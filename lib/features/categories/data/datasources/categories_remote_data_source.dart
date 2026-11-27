// Dart imports:
import 'dart:convert';

// Package imports:


// Project imports:
import 'package:kawula_pos/features/categories/data/models/managed_category_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class CategoriesRemoteDataSource extends BaseRemoteDataSource {
  const CategoriesRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<ManagedCategoryModel>> getCategories() async {
    final response = await client.get(
      apiUri('categories'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(response);
    if (body is! List) {
      throw const ApiException('Respons daftar kategori tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data kategori dari server tidak valid.');
          }
          return ManagedCategoryModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<ManagedCategoryModel> saveCategory({
    String? categoryId,
    required String name,
    required String description,
    required bool isActive,
  }) async {
    final payload = <String, Object>{
      'name': name.trim(),
      'description': description.trim(),
      'is_active': isActive,
    };
    final uri = apiUri(
      categoryId == null ? 'categories' : 'categories/$categoryId',
    );
    final headers = await authorizedHeaders(includeContentType: true);
    final response = categoryId == null
        ? await client.post(uri, headers: headers, body: jsonEncode(payload))
        : await client.patch(uri, headers: headers, body: jsonEncode(payload));
    final body = decodeResponse(response);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Respons server kategori tidak valid.');
    }
    return ManagedCategoryModel.fromJson(body);
  }

  Future<void> deleteCategory(String categoryId) async {
    final response = await client.delete(
      apiUri('categories/$categoryId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(response);
  }
}
