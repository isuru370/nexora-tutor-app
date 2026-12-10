import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/storage/app_preferences.dart';

/// Has this phone already seen the 3 welcome slides?
/// null = still checking.
class IntroCubit extends Cubit<bool?> {
  /// Ignore updates that arrive after the cubit was closed
  /// (the screen closed while a request was still running).
  @override
  void emit(bool? state) {
    if (isClosed) return;
    super.emit(state);
  }

  IntroCubit(this._preferences) : super(null);

  final AppPreferences _preferences;

  Future<void> load() async => emit(await _preferences.isIntroSeen());

  Future<void> finish() async {
    emit(true);
    await _preferences.setIntroSeen();
  }
}
