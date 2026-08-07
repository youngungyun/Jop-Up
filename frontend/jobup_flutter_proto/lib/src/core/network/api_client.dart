import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef AccessTokenProvider = Future<String?> Function();
typedef AccessTokenRefresher = Future<String?> Function();
typedef AuthenticationFailureHandler = Future<void> Function();

abstract interface class ApiClient {
  Future<ApiResponse> get(String path, {Map<String, Object?> query = const {}});

  Future<ApiResponse> post(String path, {Object? body});

  Future<ApiResponse> put(String path, {Object? body});

  Future<ApiResponse> patch(String path, {Object? body});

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

class MultipartRequestBody {
  const MultipartRequestBody({
    this.fields = const {},
    required this.files,
    this.timeout,
  });

  final Map<String, String> fields;
  final List<MultipartFilePart> files;
  final Duration? timeout;
}

class MultipartFilePart {
  const MultipartFilePart({
    required this.fieldName,
    required this.filename,
    required this.contentType,
    required this.bytes,
  });

  final String fieldName;
  final String filename;
  final String contentType;
  final List<int> bytes;
}

class HttpApiClient implements ApiClient {
  HttpApiClient({
    required this.baseUri,
    required this.accessTokenProvider,
    this.refreshAccessToken,
    this.onAuthenticationFailed,
    this.refreshExcludedPaths = const {
      '/api/auth/login',
      '/api/auth/signup',
      '/api/auth/refresh',
    },
    this.timeout = const Duration(seconds: 10),
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final Uri baseUri;
  final AccessTokenProvider accessTokenProvider;
  final AccessTokenRefresher? refreshAccessToken;
  final AuthenticationFailureHandler? onAuthenticationFailed;
  final Set<String> refreshExcludedPaths;
  final Duration timeout;
  final HttpClient _httpClient;
  Future<String?>? _refreshingAccessToken;
  Future<void>? _handlingAuthenticationFailure;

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
  Future<ApiResponse> patch(String path, {Object? body}) {
    return _send('PATCH', path, body: body);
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
    bool canRetryAfterRefresh = true,
  }) async {
    final uri = _resolve(path, query);
    final requestTimeout = body is MultipartRequestBody
        ? body.timeout ?? timeout
        : timeout;

    try {
      final request = await _httpClient
          .openUrl(method, uri)
          .timeout(requestTimeout);
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
      final accessToken = await accessTokenProvider();
      if (accessToken != null && accessToken.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $accessToken',
        );
      }
      if (body case final MultipartRequestBody multipartBody) {
        _writeMultipartBody(request, multipartBody);
      } else if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(requestTimeout);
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
        if (result.statusCode == HttpStatus.unauthorized &&
            refreshAccessToken != null &&
            !refreshExcludedPaths.contains(path)) {
          if (canRetryAfterRefresh) {
            final latestAccessToken = await accessTokenProvider();
            final refreshedToken =
                latestAccessToken != null &&
                    latestAccessToken.isNotEmpty &&
                    latestAccessToken != accessToken
                ? latestAccessToken
                : await _refreshAccessTokenOnce();
            if (refreshedToken != null && refreshedToken.isNotEmpty) {
              return _send(
                method,
                path,
                query: query,
                body: body,
                canRetryAfterRefresh: false,
              );
            }
          }
          await _handleAuthenticationFailureOnce();
        }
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

  Future<String?> _refreshAccessTokenOnce() {
    final inProgress = _refreshingAccessToken;
    if (inProgress != null) return inProgress;

    late final Future<String?> refreshFuture;
    refreshFuture = _runRefresh().whenComplete(() {
      if (identical(_refreshingAccessToken, refreshFuture)) {
        _refreshingAccessToken = null;
      }
    });
    _refreshingAccessToken = refreshFuture;
    return refreshFuture;
  }

  Future<String?> _runRefresh() async {
    try {
      return await refreshAccessToken?.call();
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleAuthenticationFailureOnce() {
    final inProgress = _handlingAuthenticationFailure;
    if (inProgress != null) return inProgress;

    late final Future<void> failureFuture;
    failureFuture = (onAuthenticationFailed?.call() ?? Future<void>.value())
        .whenComplete(() {
          if (identical(_handlingAuthenticationFailure, failureFuture)) {
            _handlingAuthenticationFailure = null;
          }
        });
    _handlingAuthenticationFailure = failureFuture;
    return failureFuture;
  }

  Uri _resolve(String path, Map<String, Object?> query) {
    final normalizedBase = baseUri.toString().endsWith('/')
        ? baseUri
        : Uri.parse('${baseUri.toString()}/');
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    final uri = normalizedBase.resolve(normalizedPath);
    if (query.isEmpty) return uri;

    final parameters = <String, Object>{};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value == null) continue;
      // Spring의 @RequestParam List<Long>은 ?ids=1&ids=2 형태를 기대한다.
      // Iterable을 toString()하면 "[1, 2]"가 되어 서버가 못 읽는다.
      if (value is Iterable) {
        final values = value
            .where((item) => item != null)
            .map((item) => item.toString())
            .toList(growable: false);
        if (values.isEmpty) continue;
        parameters[entry.key] = values;
      } else {
        parameters[entry.key] = value.toString();
      }
    }
    if (parameters.isEmpty) return uri;

    return uri.replace(queryParameters: parameters);
  }

  void _writeMultipartBody(
    HttpClientRequest request,
    MultipartRequestBody body,
  ) {
    final boundary =
        '----jobup-${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
    request.headers.contentType = ContentType(
      'multipart',
      'form-data',
      parameters: {'boundary': boundary},
    );

    for (final entry in body.fields.entries) {
      request.add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Disposition: form-data; '
          'name="${_safeMultipartHeaderValue(entry.key)}"\r\n\r\n'
          '${entry.value}\r\n',
        ),
      );
    }
    for (final file in body.files) {
      request.add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Disposition: form-data; '
          'name="${_safeMultipartHeaderValue(file.fieldName)}"; '
          'filename="${_safeMultipartHeaderValue(file.filename)}"\r\n'
          'Content-Type: ${file.contentType}\r\n\r\n',
        ),
      );
      request.add(file.bytes);
      request.add(utf8.encode('\r\n'));
    }
    request.add(utf8.encode('--$boundary--\r\n'));
  }

  String _safeMultipartHeaderValue(String value) =>
      value.replaceAll(RegExp(r'[\r\n"]'), '_');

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
