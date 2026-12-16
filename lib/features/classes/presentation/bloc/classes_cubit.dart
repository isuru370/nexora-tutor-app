import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';

class ClassesState extends Equatable {
  const ClassesState({
    this.loading = true,
    this.classes = const [],
    this.isOffline = false,
    this.error,
  });

  final bool loading;
  final List<TutorClass> classes;
  final bool isOffline;
  final String? error;

  int get pendingCount => classes.where((c) => !c.isSynced).length;

  ClassesState copyWith({
    bool? loading,
    List<TutorClass>? classes,
    bool? isOffline,
    String? error,
    bool clearError = false,
  }) {
    return ClassesState(
      loading: loading ?? this.loading,
      classes: classes ?? this.classes,
      isOffline: isOffline ?? this.isOffline,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loading, classes, isOffline, error];
}

/// The classes list on the home screen.
class ClassesCubit extends Cubit<ClassesState> {
  ClassesCubit({
    required GetClasses getClasses,
    required SyncPendingClasses syncPending,
  })  : _getClasses = getClasses,
        _syncPending = syncPending,
        super(const ClassesState());

  final GetClasses _getClasses;
  final SyncPendingClasses _syncPending;

  /// The screen may close while the server is still answering
  /// (logout, leaving home): then there is nobody to update.
  @override
  void emit(ClassesState state) {
    if (isClosed) return;
    super.emit(state);
  }

  /// Send offline saves (if any), then load the list.
  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));

    String? syncError;
    try {
      await _syncPending();
    } on Failure catch (f) {
      syncError = f.message;
    }

    try {
      final list = await _getClasses();
      emit(ClassesState(
        loading: false,
        classes: list.classes,
        isOffline: list.isOffline,
        error: syncError,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
    }
  }

  /// Called by AutoSync (internet back, app opened, every few minutes):
  /// only talks to the server when something is waiting or we were offline.
  Future<void> syncIfNeeded() async {
    if (state.loading) return;
    if (state.pendingCount > 0 || state.isOffline || state.error != null) {
      await load();
    }
  }

  /// A class was just saved on the form page
  void added(TutorClass saved) {
    emit(state.copyWith(
      classes: [saved, ...state.classes.where((c) => c.clientUuid != saved.clientUuid)],
    ));
  }
}
