import 'package:http/http.dart' as http;
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/api_header_builder.dart';
import 'package:kawula_pos/framework/core/network/api_response_decoder.dart';
import 'package:kawula_pos/framework/core/network/api_url_builder.dart';

abstract class BaseRemoteDataSource {
  const BaseRemoteDataSource(this.client, this.baseUrl, [this.readToken]);

  final http.Client client;
  final String baseUrl;
  final Future<String?> Function()? readToken;

  Uri apiUri(String path) => buildApiUri(baseUrl, path);

  Future<Map<String, String>> authorizedHeaders({
    bool includeAccept = true,
    bool includeContentType = false,
  }) async {
    final tokenReader = readToken;
    if (tokenReader == null) {
      throw StateError('Token provider is required for authorized requests.');
    }

    return {
      ...buildAuthorizationHeaders(await tokenReader()),
      if (includeAccept) 'Accept': 'application/json',
      if (includeContentType) 'Content-Type': 'application/json',
    };
  }

  Object? decodeResponse(
    http.Response response, {
    String invalidResponseMessage = 'Respons server tidak valid.',
    String? errorPrefix,
    bool allowEmptySuccess = true,
    bool trimEmptyBody = true,
    bool allowErrorMessageLists = false,
    bool allowTopLevelErrorLists = false,
    bool allowStringErrorBody = false,
    bool allowNestedErrorMessage = false,
    bool emptyErrorMessageUsesFallback = false,
  }) => decodeApiResponse(
    response,
    invalidResponseMessage: invalidResponseMessage,
    errorPrefix: errorPrefix,
    allowEmptySuccess: allowEmptySuccess,
    trimEmptyBody: trimEmptyBody,
    allowErrorMessageLists: allowErrorMessageLists,
    allowTopLevelErrorLists: allowTopLevelErrorLists,
    allowStringErrorBody: allowStringErrorBody,
    allowNestedErrorMessage: allowNestedErrorMessage,
    emptyErrorMessageUsesFallback: emptyErrorMessageUsesFallback,
  );

  Map<String, dynamic> decodeObjectResponse(
    http.Response response, {
    String invalidResponseMessage = 'Respons server tidak valid.',
    String? errorPrefix,
    bool allowEmptySuccess = true,
    bool trimEmptyBody = true,
    bool allowErrorMessageLists = false,
    bool allowTopLevelErrorLists = false,
    bool allowStringErrorBody = false,
    bool allowNestedErrorMessage = false,
    bool emptyErrorMessageUsesFallback = false,
  }) {
    final decoded = decodeResponse(
      response,
      invalidResponseMessage: invalidResponseMessage,
      errorPrefix: errorPrefix,
      allowEmptySuccess: allowEmptySuccess,
      trimEmptyBody: trimEmptyBody,
      allowErrorMessageLists: allowErrorMessageLists,
      allowTopLevelErrorLists: allowTopLevelErrorLists,
      allowStringErrorBody: allowStringErrorBody,
      allowNestedErrorMessage: allowNestedErrorMessage,
      emptyErrorMessageUsesFallback: emptyErrorMessageUsesFallback,
    );
    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiException(invalidResponseMessage);
  }
}
