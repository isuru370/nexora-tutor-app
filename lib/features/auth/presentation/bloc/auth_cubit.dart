import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';

enum AuthStatus {
  /// Checking the saved login (splash)
  checking,

  /// Show the login screen
  loggedOut,

  /// First login: ask the name
  register,

  /// Fill in the profile (first time)
  profile,

  /// Waiting for Nexora (or not approved / suspended)
  waiting,

  /// Show the app
  loggedIn,

  /// Saved login, no internet and no session saved on the phone yet.
  /// Shows "Try again".
  offline,
}

class AuthState extends Equatable {
  const AuthState(
    this.status, {
    this.session,
    this.message,
    this.isOffline = false,
  });

  final AuthStatus status;
  final Session? session;
  final String? message;

  /// The app is running from the session saved on the phone
  final bool isOffline;

  @override
  List<Object?> get props => [status, session, message, isOffline];
}

/// Who is logged in. The whole app follows this (see app.dart).
///
/// Login needs internet (the SMS code). After that the app opens with the
/// session saved on the phone when there is no internet, and refreshes it
/// from the server when there is.
class AuthCubit extends Cubit<AuthState> {
  /// Ignore updates that arrive after the cubit was closed
  /// (the screen closed while a request was still running).
  @override
  void emit(AuthState state) {
    if (isClosed) return;
    super.emit(state);
  }

  AuthCubit({
    required IsLoggedIn isLoggedIn,
    required GetSavedSession getSavedSession,
    required GetCurrentSession getCurrentSession,
    required Logout logout,
    required ClearLocalSession clearLocalSession,
  })  : _isLoggedIn = isLoggedIn,
        _getSavedSession = getSavedSession,
        _getCurrentSession = getCurrentSession,
        _logout = logout,
        _clearLocalSession = clearLocalSession,
        super(const AuthState(AuthStatus.checking));

  final IsLoggedIn _isLoggedIn;
  final GetSavedSession _getSavedSession;
  final GetCurrentSession _getCurrentSession;
  final Logout _logout;
  final ClearLocalSession _clearLocalSession;

  /// On app start
  Future<void> start() async {
    if (!await _isLoggedIn()) {
      emit(const AuthState(AuthStatus.loggedOut));
      return;
    }

    // Open at once with the saved session (works offline) ...
    final saved = await _getSavedSession();
    if (saved != null) {
      _use(saved, offline: true);
    }

    // ... then check it with the server.
    await refresh();
  }

  /// Ask the server for the latest session (also "Retry" when offline)
  Future<void> refresh() async {
    try {
      _use(await _getCurrentSession());
    } on Failure catch (f) {
      if (f.isUnauthorized || f.isForbidden) {
        // Token deleted / account disabled: back to login
        await _clearLocalSession();
        emit(AuthState(AuthStatus.loggedOut, message: f.isUnauthorized ? null : f.message));
      } else if (state.session != null) {
        // No internet / server down: keep working offline
        _use(state.session!, offline: true);
      } else {
        emit(AuthState(AuthStatus.offline, message: f.message));
      }
    }
  }

  /// After the code was verified
  void loggedIn(Session session) => _use(session);

  /// After register / profile edit / email verified ...
  void profileSaved(Session session) => _use(session);

  Future<void> logout() async {
    await _logout();
    emit(const AuthState(AuthStatus.loggedOut));
  }

  /// A logged-in call answered 401 (token deleted / expired)
  Future<void> sessionExpired() async {
    if (state.status == AuthStatus.loggedOut) return;
    await _clearLocalSession();
    emit(const AuthState(AuthStatus.loggedOut, message: 'Please log in again.'));
  }

  void _use(Session session, {bool offline = false}) {
    final status = switch (session.stage) {
      TutorStage.register => AuthStatus.register,
      TutorStage.profile => AuthStatus.profile,
      TutorStage.pending || TutorStage.rejected || TutorStage.suspended => AuthStatus.waiting,
      TutorStage.ready => AuthStatus.loggedIn,
    };

    emit(AuthState(status, session: session, isOffline: offline));
  }
}
