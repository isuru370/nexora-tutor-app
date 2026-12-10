import '../entities/tutor_class.dart';

class ClassList {
  const ClassList({required this.classes, required this.isOffline});

  /// Waiting-for-internet classes first, then the rest (newest first)
  final List<TutorClass> classes;

  /// Shown from the copy on the phone (no internet)
  final bool isOffline;
}

/// Every method throws a Failure (core/error/failure.dart) on error.
abstract class ClassRepository {
  /// From the server when online, else from the phone.
  Future<ClassList> getClasses();

  /// Saves on the server, or on the phone when offline (isSynced = false).
  Future<TutorClass> createClass(TutorClass draft);

  /// Sends classes saved offline. Returns how many were sent.
  Future<int> syncPending();
}
