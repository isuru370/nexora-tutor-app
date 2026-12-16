import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';

enum LoginStep { phone, code }

class LoginState extends Equatable {
  const LoginState({
    this.step = LoginStep.phone,
    this.mobile = '',
    this.loading = false,
    this.error,
    this.resendIn = 0,
    this.session,
  });

  final LoginStep step;

  /// 94XXXXXXXXX once the code was sent
  final String mobile;
  final bool loading;
  final String? error;

  /// Seconds until "Send again" is allowed
  final int resendIn;

  /// Set when login is done (the page passes it to AuthCubit)
  final Session? session;

  LoginState copyWith({
    LoginStep? step,
    String? mobile,
    bool? loading,
    String? error,
    bool clearError = false,
    int? resendIn,
    Session? session,
  }) {
    return LoginState(
      step: step ?? this.step,
      mobile: mobile ?? this.mobile,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      resendIn: resendIn ?? this.resendIn,
      session: session ?? this.session,
    );
  }

  @override
  List<Object?> get props => [step, mobile, loading, error, resendIn, session];
}

/// The two login steps: phone number -> SMS code.
class LoginCubit extends Cubit<LoginState> {
  /// Ignore updates that arrive after the cubit was closed
  /// (the screen closed while a request was still running).
  @override
  void emit(LoginState state) {
    if (isClosed) return;
    super.emit(state);
  }

  LoginCubit({required RequestOtp requestOtp, required VerifyOtp verifyOtp})
      : _requestOtp = requestOtp,
        _verifyOtp = verifyOtp,
        super(const LoginState());

  static const resendSeconds = 60;

  final RequestOtp _requestOtp;
  final VerifyOtp _verifyOtp;
  Timer? _timer;

  Future<void> sendCode(String input) async {
    emit(state.copyWith(loading: true, clearError: true));

    try {
      final sent = await _requestOtp(input);
      emit(state.copyWith(step: LoginStep.code, mobile: sent.mobile, loading: false));
      _startResendTimer();
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
    }
  }

  Future<void> resend() async {
    if (state.resendIn > 0 || state.loading) return;
    await sendCode(state.mobile);
  }

  Future<void> verify(String code) async {
    emit(state.copyWith(loading: true, clearError: true));

    try {
      final session = await _verifyOtp(mobile: state.mobile, code: code);
      _timer?.cancel();
      emit(state.copyWith(loading: false, session: session));
    } on Failure catch (f) {
      emit(state.copyWith(loading: false, error: f.message));
    }
  }

  void changeNumber() {
    _timer?.cancel();
    emit(const LoginState());
  }

  void _startResendTimer() {
    _timer?.cancel();
    emit(state.copyWith(resendIn: resendSeconds));

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = state.resendIn - 1;
      emit(state.copyWith(resendIn: left < 0 ? 0 : left));
      if (left <= 0) timer.cancel();
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
