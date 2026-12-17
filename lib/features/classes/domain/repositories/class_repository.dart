import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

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

  /// Sends category names and classes saved offline. Returns how many classes were sent.
  Future<int> syncPending();

  /// Edit a class on the server (needs internet)
  Future<TutorClass> updateClass(TutorClass edited);

  /// The teacher's category names (from the phone when offline).
  Future<List<CategoryType>> getCategoryTypes();

  /// Adds a name (kept on the phone and sent later when offline).
  Future<CategoryType> addCategoryType(String name);

  /// Removes a name (needs internet). Classes that used it keep their category.
  Future<void> removeCategoryType(CategoryType type);
}
