import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef AccessTokenProvider = Future<String?> Function();

abstract interface class ApiClient {
  Future<ApiResponse> get(String path, {Map<String, Object?> query = const {}});

  Future<ApiResponse> post(String path, {Object? body});

  Future<ApiResponse> put(String path, {Object? body});

  Future<ApiResponse> delete(String path, {Object? body});
}

class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    required this.data,
    required this.headers,
  });

  final int statusCode;
  final Object? data;
  final Map<String, String> headers;

  bool get isSuccessful => statusCode >= 200 && statusCode < 300;
}

class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class HttpApiClient implements ApiClient {
  HttpApiClient({
    required this.baseUri,
    required this.accessTokenProvider,
    this.timeout = const Duration(seconds: 10),
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final Uri baseUri;
  final AccessTokenProvider accessTokenProvider;
  final Duration timeout;
  final HttpClient _httpClient;

  void close() {
    _httpClient.close(force: true);
  }

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) {
    return _send('GET', path, query: query);
  }

  @override
  Future<ApiResponse> post(String path, {Object? body}) {
    return _send('POST', path, body: body);
  }

  @override
  Future<ApiResponse> put(String path, {Object? body}) {
    return _send('PUT', path, body: body);
  }

  @override
  Future<ApiResponse> delete(String path, {Object? body}) {
    return _send('DELETE', path, body: body);
  }

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    Object? body,
  }) async {
    final uri = _resolve(path, query);

    try {
      final request = await _httpClient.openUrl(method, uri).timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
      final accessToken = await accessTokenProvider();
      if (accessToken != null && accessToken.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $accessToken',
        );
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(timeout);
      final responseText = await utf8.decoder.bind(response).join();
      final parsedBody = _decodeBody(responseText);
      final responseHeaders = <String, String>{};
      response.headers.forEach((name, values) {
        responseHeaders[name] = values.join(',');
      });
      final result = ApiResponse(
        statusCode: response.statusCode,
        data: parsedBody,
        headers: responseHeaders,
      );

      if (!result.isSuccessful) {
        throw ApiException(
          statusCode: result.statusCode,
          message: _errorMessage(parsedBody),
        );
      }
      return result;
    } on ApiException {
      rethrow;
    } on TimeoutException catch (error) {
      throw ApiException(message: '요청 시간이 초과됐습니다.', cause: error);
    } on SocketException catch (error) {
      throw ApiException(message: '서버에 연결할 수 없습니다.', cause: error);
    } on FormatException catch (error) {
      throw ApiException(message: '서버 응답 형식이 올바르지 않습니다.', cause: error);
    }
  }

  Uri _resolve(String path, Map<String, Object?> query) {
    final normalizedBase = baseUri.toString().endsWith('/')
        ? baseUri
        : Uri.parse('${baseUri.toString()}/');
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    final uri = normalizedBase.resolve(normalizedPath);
    if (query.isEmpty) return uri;

    return uri.replace(
      queryParameters: {
        for (final entry in query.entries)
          if (entry.value != null) entry.key: entry.value.toString(),
      },
    );
  }

  Object? _decodeBody(String body) {
    if (body.isEmpty) return null;
    return jsonDecode(body);
  }

  String _errorMessage(Object? body) {
    if (body case {'message': final Object message}) {
      return message.toString();
    }
    return '서버 요청에 실패했습니다.';
  }
}
