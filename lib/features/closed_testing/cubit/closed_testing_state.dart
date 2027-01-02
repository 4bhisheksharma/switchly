import 'package:equatable/equatable.dart';

class ClosedTestingState extends Equatable {
  const ClosedTestingState({
    this.loading = true,
    this.eligible = false,
    this.promptHandled = false,
    this.submittedEmail,
    this.submittedAt,
    this.isSubmitting = false,
    this.errorMessage,
    this.justSucceeded = false,
    this.appVersion = '',
  });

  final bool loading;
  final bool eligible;
  final bool promptHandled;
  final String? submittedEmail;
  final DateTime? submittedAt;
  final bool isSubmitting;
  final String? errorMessage;
  final bool justSucceeded;
  final String appVersion;

  bool get hasSubmitted =>
      submittedEmail != null && submittedEmail!.trim().isNotEmpty;

  /// Also true for people who already asked for an invite: they still have to switch.
  bool get shouldShowAutoPrompt => !loading && eligible && !promptHandled;

  ClosedTestingState copyWith({
    bool? loading,
    bool? eligible,
    bool? promptHandled,
    String? submittedEmail,
    DateTime? submittedAt,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    bool? justSucceeded,
    String? appVersion,
  }) {
    return ClosedTestingState(
      loading: loading ?? this.loading,
      eligible: eligible ?? this.eligible,
      promptHandled: promptHandled ?? this.promptHandled,
      submittedEmail: submittedEmail ?? this.submittedEmail,
      submittedAt: submittedAt ?? this.submittedAt,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      justSucceeded: justSucceeded ?? this.justSucceeded,
      appVersion: appVersion ?? this.appVersion,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        eligible,
        promptHandled,
        submittedEmail,
        submittedAt,
        isSubmitting,
        errorMessage,
        justSucceeded,
        appVersion,
      ];
}
