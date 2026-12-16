import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:nexora_tutor/features/intro/domain/usecases/intro_usecases.dart';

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

  IntroCubit({required this.isSeen, required this.finishIntro}) : super(null);

  final IsIntroSeen isSeen;
  final FinishIntro finishIntro;

  Future<void> load() async => emit(await isSeen());

  Future<void> finish() async {
    emit(true);
    await finishIntro();
  }
}
