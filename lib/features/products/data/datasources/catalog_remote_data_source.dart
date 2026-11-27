// Package imports:


// Project imports:
import 'package:kawula_pos/features/products/data/models/catalog_models.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class CatalogRemoteDataSource extends BaseRemoteDataSource {
  CatalogRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<CatalogProductModel>> getProducts() async {
    final response = await client.get(
      apiUri('products'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons daftar produk tidak valid.');
    }
    final products = <CatalogProductModel>[];
    for (final item in body) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('Data produk pada katalog tidak valid.');
      }
      final product = CatalogProductModel.fromJson(item);
      if (product.isActive) products.add(product);
    }
    return products;
  }

  Future<List<CatalogCategoryModel>> getCategories() async {
    final response = await client.get(
      apiUri('categories'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(
      response,
      allowEmptySuccess: false,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons daftar kategori tidak valid.');
    }
    final categories = <CatalogCategoryModel>[];
    for (final item in body) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('Data kategori pada katalog tidak valid.');
      }
      final category = CatalogCategoryModel.fromJson(item);
      if (category.isActive) categories.add(category);
    }
    return categories;
  }

}
