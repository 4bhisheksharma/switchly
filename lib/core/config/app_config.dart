/// Central application configuration, versioning metadata, and external resource URLs.
abstract final class AppConfig {
  /// App version name, matching pubspec.yaml.
  static const String versionName = '0.0.17';

  /// App version code, matching pubspec.yaml.
  static const int versionCode = 17;

  /// Full version string (e.g. "0.0.17+17").
  static const String fullVersion = '$versionName+$versionCode';

  /// Official hosted Privacy Policy URL.
  static const String privacyPolicyUrl = 'https://app.abhishek-sharma.com.np/switchly/privacy';

  /// Official origin used for web/form submission metadata.
  static const String siteOriginUrl = 'https://app.abhishek-sharma.com.np/';

  /// Official repository LICENSE URL (GPL-3.0).
  static const String licenseUrl = 'https://github.com/4bhisheksharma/switchly/blob/main/LICENSE';

  /// Official repository URL on GitHub.
  static const String githubRepoUrl = 'https://github.com/4bhisheksharma/switchly';

  /// The site Switchly's landing page belongs to.
  static const String useThisWebUrl = 'https://www.usethisweb.com/';

  /// Official Google Play Store listing for Switchly.
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=app.utils.switchly';

  /// Where people apply to join the Google Play closed test.
  static const String closedTestingUrl = 'https://app.abhishek-sharma.com.np/#switchly';

  /// Developer contact address receiving Closed Testing requests and feature suggestions.
  static const String developerEmail = 'developer@abhishek-sharma.com.np';

  /// FormSubmit AJAX endpoint (or hashed FormSubmit alias overridden via --dart-define).
  static const String emailSubmissionEndpoint = String.fromEnvironment(
    'FORMSUBMIT_ENDPOINT',
    defaultValue: 'https://formsubmit.co/ajax/developer@abhishek-sharma.com.np',
  );
}

