import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/loan.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'loan_state.dart';

class LoanCubit extends Cubit<LoanState> {
  final ApiService api;
  final LocalDb db;

  LoanCubit(this.api, this.db) : super(const LoanState());

  Future<void> loadLoans({int? userId}) async {
    final savedUser = userId ?? (await db.getSessionUser())?.id;
    final cached = await db.getLoans(userId: savedUser);
    final lastSync = await db.getLastSync();

    if (cached.isNotEmpty) {
      emit(LoanState(
        loans: cached,
        lastSync: lastSync,
        isSyncing: true,
      ));
    } else {
      emit(LoanState(
        lastSync: lastSync,
        isLoading: true,
      ));
    }

    await syncLoans();
  }

  Future<void> syncLoans({bool notify = false}) async {
    emit(LoanState(
      loans: state.loans,
      isLoading: state.isLoading && state.loans.isEmpty,
      isSyncing: true,
      lastSync: state.lastSync,
    ));

    try {
      final fresh = await api.getLoans();
      await db.replaceLoans(fresh);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(LoanState(
        loans: fresh,
        lastSync: now,
        message: notify ? 'Data peminjaman tersinkron 🔄' : null,
      ));
    } on ApiException catch (e) {
      if (state.loans.isNotEmpty) {
        emit(LoanState(
          loans: state.loans,
          lastSync: state.lastSync,
          message: notify ? e.message : null,
          isError: notify,
        ));
      } else {
        emit(LoanState(
          loans: state.loans,
          lastSync: state.lastSync,
          errorText: e.message,
        ));
      }
    }
  }

  Future<bool> borrowBook(int bookId) async {
    emit(LoanState(
      loans: state.loans,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final newLoan = await api.borrowBook(bookId);
      await db.saveLoan(newLoan);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(LoanState(
        loans: [newLoan, ...state.loans],
        lastSync: now,
        message: 'Buku berhasil dipinjam 📖',
      ));
      return true;
    } on ApiException catch (e) {
      emit(LoanState(
        loans: state.loans,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> returnBook(int loanId) async {
    emit(LoanState(
      loans: state.loans,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final updated = await api.returnBook(loanId);
      await db.saveLoan(updated);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(LoanState(
        loans: _replaceLoan(updated),
        lastSync: now,
        message: 'Buku telah dikembalikan ✅',
      ));
      return true;
    } on ApiException catch (e) {
      emit(LoanState(
        loans: state.loans,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> deleteLoan(int loanId) async {
    emit(LoanState(
      loans: state.loans,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      await api.deleteLoan(loanId);
      await db.deleteLoan(loanId);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(LoanState(
        loans: state.loans.where((l) => l.id != loanId).toList(),
        lastSync: now,
        message: 'Data peminjaman dihapus 🗑️',
      ));
      return true;
    } on ApiException catch (e) {
      emit(LoanState(
        loans: state.loans,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<Loan?> checkLoanById(int loanId) async {
    emit(LoanState(
      loans: state.loans,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final loan = await api.getLoan(loanId);
      emit(LoanState(
        loans: state.loans,
        lastSync: state.lastSync,
        message: 'Peminjaman #${loan.id} ditemukan (${loan.status})',
      ));
      return loan;
    } on ApiException catch (e) {
      emit(LoanState(
        loans: state.loans,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return null;
    }
  }

  Future<void> clearLoans() async {
    await db.clearLoans();
    emit(const LoanState());
  }

  List<Loan> _replaceLoan(Loan newLoan) {
    return state.loans.map((l) => l.id == newLoan.id ? newLoan : l).toList();
  }
}
