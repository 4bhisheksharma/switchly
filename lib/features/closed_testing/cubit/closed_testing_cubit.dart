import 'package:flutter_bloc/flutter_bloc.dart';

import '../../feedback/data/email_submission_service.dart';
import '../data/closed_testing_repository.dart';
import 'closed_testing_state.dart';

export 'closed_testing_state.dart';

/// Controls installation-source eligibility, the GitHub edition's "moving to Play" notice,
/// and email request submission.
class ClosedTestingCubit extends Cubit<ClosedTestingState> {
  ClosedTestingCubit(this.repository) : super(const ClosedTestingState());

  final ClosedTestingRepository repository;

  Future<void> load() async {
    try {
      final source = await repository.getInstallSource();
      final eligible = source.isGithubRelease;
      final version = await repository.getAppVersionLabel();
      if (!eligible) {
        emit(ClosedTestingState(
          loading: false,
          eligible: false,
          promptHandled: true,
          appVersion: version,
        ));
        return;
      }

      final snoozed = await repository.isNoticeSnoozed();
      final saved = await repository.getSavedSubmission();
      emit(ClosedTestingState(
        loading: false,
        eligible: true,
        promptHandled: snoozed,
        submittedEmail: saved?.email,
        submittedAt: saved?.submittedAt,
        appVersion: version,
      ));
    } catch (_) {
      emit(const ClosedTestingState(
        loading: false,
        eligible: false,
        promptHandled: true,
      ));
    }
  }

  /// Quiets the startup notice for a few days.
  Future<void> dismissAutoPrompt() async {
    if (!state.promptHandled) {
      await repository.snoozeNotice(
        state.hasSubmitted
            ? ClosedTestingRepository.remindAfterRequest
            : ClosedTestingRepository.remindAfter,
      );
    }
    emit(state.copyWith(promptHandled: true, clearError: true));
  }

  Future<void> submitEmail(
    String email, {
    bool allowResubmitSameEmail = false,
  }) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(
      isSubmitting: true,
      clearError: true,
      justSucceeded: false,
    ));

    try {
      final record = await repository.submitAccessRequest(
        email: email,
        allowResubmitSameEmail: allowResubmitSameEmail,
      );
      emit(state.copyWith(
        isSubmitting: false,
        promptHandled: true,
        submittedEmail: record.email,
        submittedAt: record.submittedAt,
        justSucceeded: true,
        clearError: true,
      ));
    } on EmailSubmissionException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
        justSucceeded: false,
      ));
    } catch (_) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: 'Something went wrong while submitting your email.',
        justSucceeded: false,
      ));
    }
  }

  void clearDialogTransientState() {
    if (state.errorMessage != null || state.justSucceeded) {
      emit(state.copyWith(clearError: true, justSucceeded: false));
    }
  }

  Future<bool> openPlayStore() => repository.openPlayStore();

  Future<bool> openMailFallback(String email) =>
      repository.openMailFallback(email: email);
}
