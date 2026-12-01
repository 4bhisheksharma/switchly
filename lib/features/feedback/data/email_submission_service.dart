import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/config/app_config.dart';
import '../../../core/platform/qs_channel.dart';

/// Abstraction over HTTP POST requests for testability without network side effects.
typedef JsonPostTransport = Future<({int statusCode, String body})> Function(
  Uri uri,
  Map<String, String> headers,
  String jsonBody,
);

/// Failure raised when submitting an email request fails or requires fallback.
class EmailSubmissionException implements Exception {
  const EmailSubmissionException(
    this.message, {
    this.isOffline = false,
    this.isDuplicate = false,
  });

  final String message;
  final bool isOffline;
  final bool isDuplicate;

  @override
  String toString() => message;
}

/// Validates and delivers structured emails via FormSubmit AJAX without client secrets,
/// with an optional mailto fallback when offline or blocked.
class EmailSubmissionService {
  EmailSubmissionService({
    required this.channel,
    JsonPostTransport? postTransport,
    String? endpoint,
  })  : _customPostTransport = postTransport,
        _endpoint = endpoint ?? AppConfig.emailSubmissionEndpoint;

  final QsChannel channel;
  final JsonPostTransport? _customPostTransport;
  final String _endpoint;
  HttpClient? _client;

  HttpClient get _httpClient => _client ??= (HttpClient()
    ..connectionTimeout = const Duration(seconds: 10));

  void dispose() {
    _client?.close(force: true);
    _client = null;
  }

  static final RegExp _emailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
  );

  /// Returns `null` when [value] is a valid email address, or a validation message.
  static String? validateEmail(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Enter your Google account email address' : null;
    }
    if (trimmed.length > 254 || !_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Sends a structured email submission through FormSubmit's AJAX endpoint.
  Future<void> submit({
    required String subject,
    required String message,
    String? replyToEmail,
    Map<String, String> fields = const {},
  }) async {
    final connected = await channel.isInternetConnected();
    if (!connected) {
      throw const EmailSubmissionException(
        'No internet connection. Connect to the internet and try again.',
        isOffline: true,
      );
    }

    final uri = Uri.parse(_endpoint);
    final normalizedEmail = replyToEmail?.trim();
    final payload = <String, String>{
      '_subject': subject,
      '_template': 'table',
      '_honey': '',
      if (normalizedEmail != null && normalizedEmail.isNotEmpty) ...{
        'email': normalizedEmail,
        '_replyto': normalizedEmail,
      },
      ...fields,
      'message': message,
    };

    try {
      final transport = _customPostTransport ?? _postWithSharedClient;
      final response = await transport(
        uri,
        const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Origin': 'https://app.abhishek-sharma.com.np',
          'Referer': AppConfig.siteOriginUrl,
          'User-Agent': 'Switchly-Android-App',
        },
        jsonEncode(payload),
      );

      final parsed = _tryDecodeMap(response.body);
      final serverMessage = (parsed?['message'] as String?)?.trim();
      final successRaw = parsed?['success'];
      final isSuccessFlag =
          successRaw == true || successRaw?.toString().toLowerCase() == 'true';

      if (response.statusCode >= 200 && response.statusCode < 300 && isSuccessFlag) {
        return;
      }

      if (response.statusCode == 429) {
        throw const EmailSubmissionException(
          'Too many requests right now. Please try again shortly or use your email app.',
        );
      }

      if (serverMessage != null && serverMessage.isNotEmpty) {
        throw EmailSubmissionException(serverMessage);
      }

      throw EmailSubmissionException(
        'Submission failed (HTTP ${response.statusCode}). Please try again.',
      );
    } on EmailSubmissionException {
      rethrow;
    } on TimeoutException {
      throw const EmailSubmissionException(
        'Request timed out. Check your connection and try again.',
      );
    } on SocketException {
      throw const EmailSubmissionException(
        'Could not reach the submission service. Check your connection and try again.',
        isOffline: true,
      );
    } catch (_) {
      throw const EmailSubmissionException(
        'Could not send your request right now. Please try again.',
      );
    }
  }

  /// Opens the user's installed email app pre-filled to [AppConfig.developerEmail].
  Future<bool> openMailClientFallback({
    required String subject,
    required String body,
  }) {
    return channel.openMailto(
      to: AppConfig.developerEmail,
      subject: subject,
      body: body,
    );
  }

  static Map<String, dynamic>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<({int statusCode, String body})> _postWithSharedClient(
    Uri uri,
    Map<String, String> headers,
    String jsonBody,
  ) async {
    final request = await _httpClient.postUrl(uri);
    headers.forEach(request.headers.set);
    // Explicit Content-Length avoids Transfer-Encoding: chunked, preventing proxy/origin POST stalls.
    final bodyBytes = utf8.encode(jsonBody);
    request.contentLength = bodyBytes.length;
    request.add(bodyBytes);

    final response = await request.close().timeout(const Duration(seconds: 15));
    final body = await response.transform(utf8.decoder).join().timeout(
          const Duration(seconds: 10),
        );
    return (statusCode: response.statusCode, body: body);
  }
}
