import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';

class StudentsState extends Equatable {
  const StudentsState({
    this.loading = true,
    this.students = const [],
    this.isOffline = false,
    this.query = '',
    this.error,
  });

  final bool loading;
  final List<Student> students;
  final bool isOffline;
  final String query;
  final String? error;

  int get pendingCount => students.where((s) => !s.isSynced).length;

  /// Search on the phone: name, card number or parent mobile
  List<Student> get filtered {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return students;

    final digits = q.replaceAll(RegExp(r'\D'), '');
    final mobileTail = digits.length >= 4 ? (digits.startsWith('0') ? digits.substring(1) : digits) : null;

    return students.where((s) {
      return s.initialName.toLowerCase().contains(q) ||
          (s.fullName ?? '').toLowerCase().contains(q) ||
          s.cardNumber.toLowerCase().contains(q) ||
          (mobileTail != null && s.guardianMobile.contains(mobileTail));
    }).toList();
  }

  /// Grades already used (for quick picks on the form)
  List<String> get grades {
    final set = {for (final s in students) if (s.grade != null && s.grade!.isNotEmpty) s.grade!};
    return set.toList()..sort();
  }

  StudentsState copyWith({
    bool? loading,
    List<Student>? students,
    bool? isOffline,
    String? query,
    String? error,
    bool clearError = false,
  }) {
    return StudentsState(
      loading: loading ?? this.loading,
      students: students ?? this.students,
      isOffline: isOffline ?? this.isOffline,
      query: query ?? this.query,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loading, students, isOffline, query, error];
}

/// The students tab.
class StudentsCubit extends Cubit<StudentsState> {
  StudentsCubit({
    required GetStudents getStudents,
    required SyncPendingStudents syncPending,
  })  : _getStudents = getStudents,
        _syncPending = syncPending,
        super(const StudentsState());

  final GetStudents _getStudents;
  final SyncPendingStudents _syncPending;

  /// Ignore updates that arrive after the screen closed
  @override
  void emit(StudentsState state) {
    if (isClosed) return;
    super.emit(state);
  }

  /// Send offline adds (if any), then load the list.
  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));

    String? syncError;
    try {
      await _syncPending();
    } on Failure catch (f) {
      syncError = f.message;
    }

    try {
      final list = await _getStudents();
      emit(state.copyWith(
        loading: false,
        students: list.students,
        isOffline: list.isOffline,
        error: syncError,
        clearError: syncError == null,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
    }
  }

  /// Called by AutoSync: only talks to the server when needed
  Future<void> syncIfNeeded() async {
    if (state.loading) return;
    if (state.pendingCount > 0 || state.isOffline || state.error != null) {
      await load();
    }
  }

  void search(String query) => emit(state.copyWith(query: query));

  /// A student changed (e.g. a new card)
  void updated(Student saved) {
    emit(state.copyWith(
      students: [
        for (final s in state.students)
          if (s.clientUuid == saved.clientUuid || (saved.id != null && s.id == saved.id)) saved else s,
      ],
    ));
  }

  void added(Student saved) {
    emit(state.copyWith(
      students: [saved, ...state.students.where((s) => s.clientUuid != saved.clientUuid)],
    ));
  }
}
