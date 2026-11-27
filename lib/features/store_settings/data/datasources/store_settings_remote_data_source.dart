// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:http/http.dart' as http;

// Project imports:
import 'package:kawula_pos/features/shared/domain/value_objects/image_upload_input.dart';
import 'package:kawula_pos/features/store_settings/data/models/store_settings_model.dart';
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/base_remote_data_source.dart';

class StoreSettingsRemoteDataSource extends BaseRemoteDataSource {
  StoreSettingsRemoteDataSource(
    super.client,
    super.baseUrl,
    super.readToken,
  );

  Future<StoreSettingsModel> getSettings() async {
    final response = await client.get(
      apiUri('store-settings'),
      headers: await authorizedHeaders(),
    );
    return StoreSettingsModel.fromJson(
      decodeObjectResponse(
        response,
        allowEmptySuccess: true,
        allowErrorMessageLists: true,
        emptyErrorMessageUsesFallback: true,
      ),
    );
  }

  Future<StoreSettingsModel> updateSettings(StoreSettingsModel settings) async {
    final response = await client.patch(
      apiUri('store-settings'),
      headers: await authorizedHeaders(includeContentType: true),
      body: jsonEncode(settings.toJson()),
    );
    return StoreSettingsModel.fromJson(
      decodeObjectResponse(
        response,
        allowEmptySuccess: true,
        allowErrorMessageLists: true,
        emptyErrorMessageUsesFallback: true,
      ),
    );
  }

  Future<String> uploadLogo(ImageUploadInput image) async {
    final namedExtension = image.extension;
    final mimeExtension = switch (image.mimeType?.toLowerCase()) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/gif' => 'gif',
      _ => '',
    };
    final extension =
        const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(namedExtension)
        ? namedExtension
        : mimeExtension;
    if (!const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(extension)) {
      throw const ApiException(
        'Format logo harus JPG, JPEG, PNG, WEBP, atau GIF.',
      );
    }
    final request = http.MultipartRequest(
      'POST',
      apiUri('store-settings/upload-logo'),
    );
    request.headers.addAll(await authorizedHeaders());
    final filename =
        const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(namedExtension)
        ? image.fileName
        : 'store-logo.$extension';
    final file = await http.MultipartFile.fromPath(
      'logo',
      image.path,
      filename: filename,
    );
    request.files.add(file);
    final streamedResponse = await client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    final body = decodeObjectResponse(
      response,
      allowEmptySuccess: true,
      allowErrorMessageLists: true,
      emptyErrorMessageUsesFallback: true,
    );
    final url = body['url'];
    if (url is! String || url.isEmpty) {
      throw const ApiException('URL logo dari server tidak valid.');
    }
    return url;
  }

}
