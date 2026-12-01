import '../../../core/config/app_config.dart';
import '../../../core/platform/qs_channel.dart';
import 'email_submission_service.dart';

/// Handles sending feature suggestions directly to [AppConfig.developerEmail] via
/// [EmailSubmissionService], with an email-app fallback if unavailable.
class SuggestionRepository {
  SuggestionRepository({
    required this.channel,
    EmailSubmissionService? emailService,
  }) : _emailService = emailService ?? EmailSubmissionService(channel: channel);

  static const String baseSubject = 'Switchly - Feature Suggestion';

  final QsChannel channel;
  final EmailSubmissionService _emailService;
  InstallSourceInfo? _cachedSource;
  String? _cachedVersionLabel;

  Future<InstallSourceInfo> _getInstallSource() async =>
      _cachedSource ??= await channel.getInstallSource();

  Future<void> submitSuggestion({
    required String title,
    required String details,
    String? replyEmail,
  }) async {
    final cleanDetails = details.trim();
    if (cleanDetails.length < 5) {
      throw const EmailSubmissionException(
        'Please describe the feature you would like (at least 5 characters).',
      );
    }

    final cleanReply = replyEmail?.trim();
    if (cleanReply != null && cleanReply.isNotEmpty) {
      final emailError = EmailSubmissionService.validateEmail(cleanReply);
      if (emailError != null) {
        throw EmailSubmissionException(emailError);
      }
    }

    final metadata = await Future.wait([
      _getVersionLabel(),
      _getInstallSource(),
    ]);
    final versionLabel = metadata[0] as String;
    final source = metadata[1] as InstallSourceInfo;
    final timestampIso = DateTime.now().toUtc().toIso8601String();
    final cleanTitle = title.trim();
    final subject = cleanTitle.isEmpty ? baseSubject : '$baseSubject: $cleanTitle';

    final body = buildSuggestionBody(
      title: cleanTitle,
      details: cleanDetails,
      replyEmail: cleanReply,
      versionLabel: versionLabel,
      timestampIso: timestampIso,
      installSource: source,
    );

    await _emailService.submit(
      subject: subject,
      replyToEmail: (cleanReply != null && cleanReply.isNotEmpty) ? cleanReply : null,
      message: body,
      fields: {
        if (cleanTitle.isNotEmpty) 'feature_title': cleanTitle,
        'app_version': versionLabel,
        'install_flavor': source.flavor.isEmpty ? 'unknown' : source.flavor,
        'submitted_at': timestampIso,
      },
    );
  }

  Future<bool> openMailFallback({
    required String title,
    required String details,
    String? replyEmail,
  }) async {
    final cleanTitle = title.trim();
    final cleanDetails = details.trim();
    final cleanReply = replyEmail?.trim();
    final metadata = await Future.wait([
      _getVersionLabel(),
      _getInstallSource(),
    ]);
    final versionLabel = metadata[0] as String;
    final source = metadata[1] as InstallSourceInfo;
    final timestampIso = DateTime.now().toUtc().toIso8601String();

    return _emailService.openMailClientFallback(
      subject: cleanTitle.isEmpty ? baseSubject : '$baseSubject: $cleanTitle',
      body: buildSuggestionBody(
        title: cleanTitle,
        details: cleanDetails,
        replyEmail: cleanReply,
        versionLabel: versionLabel,
        timestampIso: timestampIso,
        installSource: source,
      ),
    );
  }

  Future<String> _getVersionLabel() async {
    if (_cachedVersionLabel != null) return _cachedVersionLabel!;
    try {
      final info = await channel.getAppVersion();
      if (info.versionName.isNotEmpty) {
        return _cachedVersionLabel = 'v${info.versionName}+${info.versionCode}';
      }
    } catch (_) {
      // Fallback for tests.
    }
    return _cachedVersionLabel = 'v${AppConfig.fullVersion}';
  }

  static String buildSuggestionBody({
    required String title,
    required String details,
    required String? replyEmail,
    required String versionLabel,
    required String timestampIso,
    required InstallSourceInfo installSource,
  }) {
    final buffer = StringBuffer()..writeln('Switchly Feature Suggestion');
    if (title.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Title: $title');
    }
    buffer
      ..writeln()
      ..writeln('Details:')
      ..writeln(details)
      ..writeln()
      ..writeln('---');
    if (replyEmail != null && replyEmail.isNotEmpty) {
      buffer.writeln('Reply Email: $replyEmail');
    }
    buffer
      ..writeln('App Version: $versionLabel')
      ..writeln(
        'Install Flavor: ${installSource.flavor.isEmpty ? 'unknown' : installSource.flavor}',
      )
      ..writeln('Submitted At (UTC): $timestampIso');
    return buffer.toString().trim();
  }
}
