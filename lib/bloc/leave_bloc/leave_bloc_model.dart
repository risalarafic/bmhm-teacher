import '../../models/leave_application.dart';

class LeaveBlocModel {
  LeaveBlocModel({
    this.isLoading = true,
    this.isSubmitting = false,
    this.applications = const [],
    this.error,
  });

  final bool isLoading;
  final bool isSubmitting;
  final List<LeaveApplication> applications;
  final String? error;

  LeaveBlocModel copyWith({
    bool? isLoading,
    bool? isSubmitting,
    List<LeaveApplication>? applications,
    String? error,
    bool clearError = false,
  }) {
    return LeaveBlocModel(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      applications: applications ?? this.applications,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
