import '../models/loan.dart';

class LoanState {
  final List<Loan> loans;
  final bool isLoading;
  final bool isSyncing;
  final bool isSaving;
  final DateTime? lastSync;
  final String? errorText;
  final String? message;
  final bool isError;

  const LoanState({
    this.loans = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.isSaving = false,
    this.lastSync,
    this.errorText,
    this.message,
    this.isError = false,
  });
}
