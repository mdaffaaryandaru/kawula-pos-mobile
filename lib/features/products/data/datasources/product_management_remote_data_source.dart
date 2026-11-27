// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:http/http.dart' as http;

// Project imports:
import 'package:kawula_pos/features/products/data/models/product_management_models.dart';
import 'package:kawula_pos/features/products/domain/entities/catalog_product.dart';
import 'package:kawula_pos/features/shared/domain/value_objects/image_upload_input.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class ProductManagementRemoteDataSource extends BaseRemoteDataSource {
  ProductManagementRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<List<ManagedProductModel>> getProducts() async {
    final response = await client.get(
      apiUri('products'),
      headers: await authorizedHeaders(),
    );
    final body = decodeResponse(
      response,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! List) {
      throw const ApiException('Respons daftar produk tidak valid.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('Data produk dari server tidak valid.');
          }
          return ManagedProductModel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<List<String>> uploadProductImages(
    List<ImageUploadInput> images,
  ) async {
    if (images.isEmpty) return const [];
    if (images.length > 5) {
      throw const ApiException('Maksimal 5 gambar produk sekali upload.');
    }

    final request = http.MultipartRequest('POST', apiUri('products/upload'));
    request.headers.addAll(await authorizedHeaders());
    final files = await Future.wait(
      images.map((image) async {
        final filename = image.fileName;
        final extension = image.extension;
        if (!const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(extension)) {
          throw ApiException('Format gambar $filename tidak didukung.');
        }
        final path = image.path;
        if (path.isEmpty) {
          throw ApiException('Lokasi file gambar $filename tidak tersedia.');
        }
        return http.MultipartFile.fromPath('images', path, filename: filename);
      }),
    );
    request.files.addAll(files);
    final streamedResponse = await client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    final body = decodeResponse(
      response,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    if (body is! Map<String, dynamic> || body['urls'] is! List) {
      throw const ApiException('Respons upload gambar tidak valid.');
    }
    final urls = (body['urls'] as List)
        .map((value) {
          if (value is! String || value.isEmpty) {
            throw const ApiException('URL gambar dari server tidak valid.');
          }
          return value;
        })
        .toList(growable: false);
    if (urls.length != images.length) {
      throw const ApiException('Jumlah gambar yang diunggah tidak sesuai.');
    }
    return urls;
  }

  Future<ManagedProductModel> saveProduct({
    String? productId,
    required String name,
    required num price,
    required num stock,
    required String categoryId,
    required List<String> variantGroupIds,
    required List<ProductImage> images,
    required bool isActive,
    String? discountId,
  }) async {
    final imagePayload = images
        .map((image) => {'url': image.url, 'is_main': image.isMain})
        .toList(growable: false);
    final payload = <String, Object?>{
      'name': name.trim(),
      'price': price,
      'stock': stock,
      'image_url': images.where((image) => image.isMain).firstOrNull?.url ?? '',
      'images': imagePayload,
      'category_id': categoryId,
      'variant_groups': variantGroupIds,
      'is_active': isActive,
      'discount_id': discountId,
    };
    final uri = apiUri(productId == null ? 'products' : 'products/$productId');
    final headers = await authorizedHeaders(includeContentType: true);
    final response = productId == null
        ? await client.post(uri, headers: headers, body: jsonEncode(payload))
        : await client.patch(uri, headers: headers, body: jsonEncode(payload));
    return ManagedProductModel.fromJson(
      decodeObjectResponse(
        response,
        allowErrorMessageLists: true,
        emptyErrorMessageUsesFallback: true,
      ),
    );
  }

  Future<void> addRecipe({
    required String productId,
    required String inventoryId,
    required num quantity,
    required String unitId,
    required num conversionFactor,
  }) async {
    final response = await client.post(
      apiUri('products/$productId/recipes'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode({
        'inventory_id': inventoryId,
        'quantity': quantity,
        'unit_id': unitId,
        'conversion_factor': conversionFactor,
      }),
    );
    decodeObjectResponse(
      response,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  Future<void> removeRecipe({
    required String productId,
    required int recipeIndex,
  }) async {
    final response = await client.delete(
      apiUri('products/$productId/recipes/$recipeIndex'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(
      response,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }

  Future<void> deleteProduct(String productId) async {
    final response = await client.delete(
      apiUri('products/$productId'),
      headers: await authorizedHeaders(),
    );
    decodeResponse(
      response,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
  }
}
