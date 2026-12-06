import 'package:equatable/equatable.dart';

sealed class NotificationVaultEvent extends Equatable {
  const NotificationVaultEvent();

  @override
  List<Object?> get props => [];
}

final class NotificationVaultStarted extends NotificationVaultEvent {
  const NotificationVaultStarted();
}

final class NotificationVaultRefreshed extends NotificationVaultEvent {
  const NotificationVaultRefreshed();
}

final class NotificationVaultSearchChanged extends NotificationVaultEvent {
  const NotificationVaultSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class NotificationVaultAppFilterChanged extends NotificationVaultEvent {
  const NotificationVaultAppFilterChanged(this.packageName);

  final String? packageName;

  @override
  List<Object?> get props => [packageName];
}

final class NotificationVaultOtpOnlyToggled extends NotificationVaultEvent {
  const NotificationVaultOtpOnlyToggled(this.otpOnly);

  final bool otpOnly;

  @override
  List<Object?> get props => [otpOnly];
}

final class NotificationVaultCaptureToggled extends NotificationVaultEvent {
  const NotificationVaultCaptureToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class NotificationVaultRetentionChanged extends NotificationVaultEvent {
  const NotificationVaultRetentionChanged(this.retentionDays);

  final int retentionDays;

  @override
  List<Object?> get props => [retentionDays];
}

final class NotificationVaultExcludedAppsSaved extends NotificationVaultEvent {
  const NotificationVaultExcludedAppsSaved(this.excludedPackages);

  final List<String> excludedPackages;

  @override
  List<Object?> get props => [excludedPackages];
}

final class NotificationVaultEntryDeleted extends NotificationVaultEvent {
  const NotificationVaultEntryDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class NotificationVaultCleared extends NotificationVaultEvent {
  const NotificationVaultCleared();
}
