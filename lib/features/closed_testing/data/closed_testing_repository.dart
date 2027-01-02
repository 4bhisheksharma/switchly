import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/platform/qs_channel.dart';
import '../../../core/storage/pref_keys.dart';
import '../../feedback/data/email_submission_service.dart';

/// Persisted metadata for a previously submitted Play Closed Testing access request.
class ClosedTestingSubmissionRecord {
  const ClosedTestingSubmissionRecord({
    required this.email,
    this.submittedAt,
  });

  final String email;
  final DateTime? submittedAt;
}

/// Manages installation-source detection, local invitation persistence, and email submission.
class ClosedTestingRepository {
  ClosedTestingRepository({
    required this.channel,
    EmailSubmissionService? emailService,
  }) : _emailService = emailService ?? EmailSubmissionService(channel: channel);

  static const String accessRequestSubject =
      'Switchly - Closed Testing Access Request';

  /// How long the startup notice stays quiet after it is closed.
  static const Duration remindAfter = Duration(days: 3);

  /// The same, once an invite was requested and the person is waiting for it.
  static const Duration remindAfterRequest = Duration(days: 7);

  final QsChannel channel;
  final EmailSubmissionService _emailService;
  InstallSourceInfo? _cachedSource;
  String? _cachedVersionLabel;

  Future<InstallSourceInfo> getInstallSource() async =>
      _cachedSource ??= await channel.getInstallSource();

  Future<String> getAppVersionLabel() async {
    if (_cachedVersionLabel != null) return _cachedVersionLabel!;
    try {
      final info = await channel.getAppVersion();
      if (info.versionName.isNotEmpty) {
        return _cachedVersionLabel = 'v${info.versionName}+${info.versionCode}';
      }
    } catch (_) {
      // Fallback for unit tests or missing platform channel.
    }
    return _cachedVersionLabel = 'v${AppConfig.fullVersion}';
  }

  /// Whether the startup notice was seen recently enough to stay quiet for now.
  Future<bool> isNoticeSnoozed() async {
    final prefs = await SharedPreferences.getInstance();
    final remindAt = DateTime.tryParse(prefs.getString(PrefKeys.githubSunsetRemindAt) ?? '');
    return remindAt != null && DateTime.now().isBefore(remindAt);
  }

  Future<void> snoozeNotice(Duration duration) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      PrefKeys.githubSunsetRemindAt,
      DateTime.now().add(duration).toUtc().toIso8601String(),
    );
  }

  Future<ClosedTestingSubmissionRecord?> getSavedSubmission() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(PrefKeys.closedTestingSubmittedEmail);
    if (email == null || email.trim().isEmpty) return null;
    final rawAt = prefs.getString(PrefKeys.closedTestingSubmittedAt);
    return ClosedTestingSubmissionRecord(
      email: email.trim(),
      submittedAt: rawAt != null ? DateTime.tryParse(rawAt) : null,
    );
  }

  /// Sends a closed testing access request to [AppConfig.developerEmail] and
  /// persists the submitted email locally only after confirmed delivery.
  Future<ClosedTestingSubmissionRecord> submitAccessRequest({
    required String email,
    bool allowResubmitSameEmail = false,
  }) async {
    final normalized = email.trim();
    final validationError = EmailSubmissionService.validateEmail(normalized);
    if (validationError != null) {
      throw EmailSubmissionException(validationError);
    }

    final existing = await getSavedSubmission();
    if (!allowResubmitSameEmail &&
        existing != null &&
        existing.email.toLowerCase() == normalized.toLowerCase()) {
      throw EmailSubmissionException(
        'Access request already submitted for ${existing.email}.',
        isDuplicate: true,
      );
    }

    final metadata = await Future.wait([
      getInstallSource(),
      getAppVersionLabel(),
    ]);
    final source = metadata[0] as InstallSourceInfo;
    final versionLabel = metadata[1] as String;
    final now = DateTime.now().toUtc();
    final timestampIso = now.toIso8601String();

    final body = buildRequestBody(
      email: normalized,
      versionLabel: versionLabel,
      timestampIso: timestampIso,
      installSource: source,
    );

    await _emailService.submit(
      subject: accessRequestSubject,
      replyToEmail: normalized,
      message: body,
      fields: {
        'tester_email': normalized,
        'app_version': versionLabel,
        'requested_at': timestampIso,
        'install_flavor': source.flavor.isEmpty ? 'unknown' : source.flavor,
        if (source.installingPackage != null)
          'installer_package': source.installingPackage!,
      },
    );

    await snoozeNotice(remindAfterRequest);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PrefKeys.closedTestingSubmittedEmail, normalized);
    await prefs.setString(PrefKeys.closedTestingSubmittedAt, timestampIso);

    return ClosedTestingSubmissionRecord(
      email: normalized,
      submittedAt: now.toLocal(),
    );
  }

  Future<bool> openPlayStore() => channel.openUrl(AppConfig.playStoreUrl);

  Future<bool> openMailFallback({required String email}) async {
    final metadata = await Future.wait([
      getInstallSource(),
      getAppVersionLabel(),
    ]);
    final source = metadata[0] as InstallSourceInfo;
    final versionLabel = metadata[1] as String;
    final timestampIso = DateTime.now().toUtc().toIso8601String();
    return _emailService.openMailClientFallback(
      subject: accessRequestSubject,
      body: buildRequestBody(
        email: email.trim(),
        versionLabel: versionLabel,
        timestampIso: timestampIso,
        installSource: source,
      ),
    );
  }

  static String buildRequestBody({
    required String email,
    required String versionLabel,
    required String timestampIso,
    required InstallSourceInfo installSource,
  }) {
    final buffer = StringBuffer()
      ..writeln('Google Play Closed Testing Access Request')
      ..writeln()
      ..writeln('Google Account Email: $email')
      ..writeln('App Version: $versionLabel')
      ..writeln('Requested At (UTC): $timestampIso')
      ..writeln(
        'Install Flavor: ${installSource.flavor.isEmpty ? 'unknown' : installSource.flavor}',
      );
    if (installSource.installingPackage != null &&
        installSource.installingPackage!.isNotEmpty) {
      buffer.writeln('Installer Package: ${installSource.installingPackage}');
    }
    buffer
      ..writeln()
      ..writeln('Please add this Google account to Switchly Closed Testing:')
      ..writeln(AppConfig.playStoreUrl);
    return buffer.toString().trim();
  }
}
