import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_local_data_source.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_remote_data_source.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class_model.dart';
import 'package:nexora_tutor/features/classes/data/repositories/class_repository_impl.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';

TutorClass draft({
  String name = 'Grade 11 Maths',
  String start = '08:00',
  String end = '10:00',
  DateTime? from,
  DateTime? to,
  double amount = 2000,
  List<ClassSchedule>? days,
}) =>
    TutorClass(
      clientUuid: 'uuid-1',
      name: name,
      grade: '11',
      subject: 'Maths',
      categories: [
        ClassCategory(
          name: 'Theory',
          feeType: FeeType.monthly,
          schedules: days ?? [ClassSchedule(dayOfWeek: 6, startTime: start, endTime: end)],
          startMonth: from ?? DateTime(2027, 1),
          endMonth: to ?? DateTime(2027, 12),
          feeOptions: [
            FeeOption(name: 'Normal', amount: amount, isDefault: true),
            const FeeOption(name: '50% discount', amount: 1000),
          ],
        ),
      ],
    );

class FakeRemote implements ClassRemoteDataSource {
  bool offline = false;
  final created = <TutorClass>[];
  TutorClass? updated;

  @override
  Future<TutorClass> update(TutorClass c) async {
    if (offline) throw ApiException('No internet connection.');
    if (c.categories.any((cat) => cat.feeOptions.isEmpty)) {
      throw ApiException('A fee students pay cannot be removed.', statusCode: 422);
    }
    return updated = TutorClass(id: c.id, clientUuid: c.clientUuid, name: c.name, categories: c.categories);
  }
  final types = <CategoryType>[
    const CategoryType(id: 1, name: 'Theory'),
    const CategoryType(id: 2, name: 'Revision'),
    const CategoryType(id: 3, name: 'Paper class'),
  ];

  @override
  Future<List<CategoryType>> categoryTypes() async {
    if (offline) throw ApiException('No internet connection.');
    return List.of(types);
  }

  @override
  Future<CategoryType> addCategoryType(String name) async {
    if (offline) throw ApiException('No internet connection.');
    final existing = types.where((t) => t.name.toLowerCase() == name.toLowerCase());
    if (existing.isNotEmpty) return existing.first;
    final type = CategoryType(id: types.length + 1, name: name);
    types.add(type);
    return type;
  }

  @override
  Future<void> removeCategoryType(int id) async {
    if (offline) throw ApiException('No internet connection.');
    types.removeWhere((t) => t.id == id);
  }

  @override
  Future<List<TutorClass>> list() async {
    if (offline) throw ApiException('No internet connection.');
    return created;
  }

  @override
  Future<TutorClass> create(TutorClass draft) async {
    if (offline) throw ApiException('No internet connection.');
    final saved = TutorClassModel.fromJson({...TutorClassModel.toJson(draft), 'id': created.length + 1, 'is_synced': true});
    created.add(saved);
    return saved;
  }
}

class FakeLocal implements ClassLocalDataSource {
  List<TutorClass> cache = [];

  @override
  Future<void> replaceInCache(TutorClass saved) async => cache = [for (final c in cache) c.id == saved.id ? saved : c];
  List<TutorClass> pending = [];
  List<CategoryType> typeCache = [];
  List<String> pendingTypes = [];

  @override
  Future<List<CategoryType>> getCategoryTypes() async => typeCache;

  @override
  Future<void> saveCategoryTypes(List<CategoryType> types) async => typeCache = types;

  @override
  Future<List<String>> getPendingTypeNames() async => List.of(pendingTypes);

  @override
  Future<void> savePendingTypeNames(List<String> names) async => pendingTypes = names;

  @override
  Future<List<TutorClass>> getCached() async => cache;

  @override
  Future<void> saveCached(List<TutorClass> classes) async => cache = classes;

  @override
  Future<List<TutorClass>> getPending() async => List.of(pending);

  @override
  Future<void> addPending(TutorClass draft) async => pending = [...pending, draft];

  @override
  Future<void> removePending(String clientUuid) async =>
      pending = pending.where((c) => c.clientUuid != clientUuid).toList();

  @override
  Future<void> addToCache(TutorClass saved) async => cache = [saved, ...cache];
}

void main() {
  group('CreateClass.validate', () {
    test('a good class passes', () {
      expect(CreateClass.validate(draft()), isNull);
    });

    test('catches the same problems as the server', () {
      expect(CreateClass.validate(draft(name: ' ')), isNotNull);
      expect(CreateClass.validate(draft(start: '10:00', end: '08:00')), contains('end time'));
      expect(CreateClass.validate(draft(from: DateTime(2027, 5), to: DateTime(2027, 4))), contains('end month'));
      expect(CreateClass.validate(draft(from: DateTime(2027, 1), to: DateTime(2029, 1))), contains('24 months'));
      expect(CreateClass.validate(draft(amount: -1)), contains('less than 0'));
      expect(CreateClass.validate(draft(days: const [])), contains('at least one day'));
    });

    test('several days a week; the same day only when times do not overlap', () {
      const sat = ClassSchedule(dayOfWeek: 6, startTime: '08:00', endTime: '10:00');
      const wed = ClassSchedule(dayOfWeek: 3, startTime: '16:00', endTime: '18:00', hall: 'Hall B');
      const satOverlap = ClassSchedule(dayOfWeek: 6, startTime: '09:00', endTime: '11:00');
      const satEvening = ClassSchedule(dayOfWeek: 6, startTime: '16:00', endTime: '18:00');

      expect(CreateClass.validate(draft(days: const [sat, wed])), isNull);
      expect(CreateClass.validate(draft(days: const [sat, satEvening])), isNull);
      expect(CreateClass.validate(draft(days: const [sat, satOverlap])), contains('overlap'));
    });
  });

  test('the request JSON matches the server', () {
    final json = TutorClassModel.toRequestJson(draft());
    final category = (json['categories'] as List).first as Map<String, dynamic>;

    expect(json['client_uuid'], 'uuid-1');
    expect(category['fee_type'], 'monthly');
    expect(category['schedules'], [
      {'day_of_week': 6, 'start_time': '08:00', 'end_time': '10:00', 'hall': null},
    ]);
    expect(category['start_month'], '2027-01');
    expect(category['end_month'], '2027-12');
    expect((category['fee_options'] as List).first, {'name': 'Normal', 'amount': 2000.0, 'is_default': true});
  });

  test('reads several days from the server, and the older one-day shape', () {
    final c = TutorClassModel.fromJson({
      'id': 1,
      'client_uuid': 'x',
      'name': 'Grade 11 Maths',
      'categories': [
        {
          'name': 'Theory',
          'fee_type': 'weekly',
          'start_month': '2027-01',
          'end_month': '2027-12',
          'schedules': [
            {'id': 5, 'day_of_week': 6, 'start_time': '08:00', 'end_time': '10:00', 'hall': null},
            {'id': 6, 'day_of_week': 3, 'start_time': '16:00', 'end_time': '18:00', 'hall': 'Hall B'},
          ],
          'fee_options': [],
        },
        {
          'id': 9,
          'name': 'Paper',
          'fee_type': 'monthly',
          'day_of_week': 2,
          'start_time': '14:00',
          'end_time': '16:00',
          'start_month': '2027-01',
          'end_month': '2027-01',
          'fee_options': [],
        },
      ],
    });

    expect(c.categories[0].schedules, hasLength(2));
    expect(c.categories[0].daysSummary, 'Sat 08:00, Wed 16:00');
    expect(c.categories[0].feeType, FeeType.weekly);
    expect(c.categories[1].schedules.single.dayOfWeek, 2);
    expect(c.categories[1].schedules.single.id, isNull);
  });

  test('the offline copy survives a save and load', () {
    final c = draft();
    expect(TutorClassModel.fromJson(TutorClassModel.toJson(c)), c);
  });

  group('ClassRepositoryImpl', () {
    test('saves on the phone when offline, sends it later', () async {
      final remote = FakeRemote()..offline = true;
      final local = FakeLocal();
      final repo = ClassRepositoryImpl(remote: remote, local: local);

      final saved = await repo.createClass(draft());
      expect(saved.isSynced, isFalse);
      expect(local.pending, hasLength(1));

      final offlineList = await repo.getClasses();
      expect(offlineList.isOffline, isTrue);
      expect(offlineList.classes.single.isSynced, isFalse);

      remote.offline = false;
      expect(await repo.syncPending(), 1);
      expect(local.pending, isEmpty);

      final online = await repo.getClasses();
      expect(online.isOffline, isFalse);
      expect(online.classes.single.id, 1);
      expect(online.classes.single.isSynced, isTrue);
    });

    test('auto sync sends offline saves when the internet is back', () async {
      final remote = _CountingRemote()..offline = true;
      final local = FakeLocal();
      final repo = ClassRepositoryImpl(remote: remote, local: local);
      final cubit = ClassesCubit(getClasses: GetClasses(repo), syncPending: SyncPendingClasses(repo));

      await cubit.load();
      cubit.added(await repo.createClass(draft()));
      expect(cubit.state.pendingCount, 1);

      // Still offline: nothing changes
      await cubit.syncIfNeeded();
      expect(local.pending, hasLength(1));

      // Internet back
      remote.offline = false;
      await cubit.syncIfNeeded();
      expect(local.pending, isEmpty);
      expect(cubit.state.pendingCount, 0);
      expect(cubit.state.isOffline, isFalse);

      // Nothing waiting: no extra server calls
      final calls = remote.lists;
      await cubit.syncIfNeeded();
      expect(remote.lists, calls);
      await cubit.close();
    });

    test('my own category names: add online, add offline and send later', () async {
      final remote = FakeRemote();
      final local = FakeLocal();
      final repo = ClassRepositoryImpl(remote: remote, local: local);

      expect((await repo.getCategoryTypes()).map((t) => t.name), ['Theory', 'Revision', 'Paper class']);

      final group = await repo.addCategoryType('Group class');
      expect(group.id, 4);

      remote.offline = true;
      final individual = await repo.addCategoryType('Individual');
      expect(individual.isSynced, isFalse);

      final offlineNames = (await repo.getCategoryTypes()).map((t) => t.name);
      expect(offlineNames, containsAll(['Group class', 'Individual']));

      remote.offline = false;
      await repo.syncPending();
      expect(local.pendingTypes, isEmpty);
      expect(remote.types.map((t) => t.name), contains('Individual'));

      await repo.removeCategoryType(group);
      expect(remote.types.map((t) => t.name), isNot(contains('Group class')));
    });

    test('with no internet and nothing saved, the 3 defaults are shown', () async {
      final repo = ClassRepositoryImpl(remote: FakeRemote()..offline = true, local: FakeLocal());

      expect((await repo.getCategoryTypes()).map((t) => t.name), ['Theory', 'Revision', 'Paper class']);
    });

    test('a server validation error is shown, not saved offline', () async {
      final local = FakeLocal();
      final repo = ClassRepositoryImpl(remote: _Rejecting(), local: local);

      await expectLater(
        repo.createClass(draft()),
        throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.validation)),
      );
      expect(local.pending, isEmpty);
    });
  });

  group('edit a class', () {
    late FakeRemote remote;
    late FakeLocal local;
    late UpdateClass update;
    final saved = TutorClass(
      id: 7,
      clientUuid: 'u-7',
      name: 'Grade 11 Maths',
      categories: [
        ClassCategory(
          id: 1,
          name: 'Theory',
          feeType: FeeType.monthly,
          startMonth: DateTime(2027),
          endMonth: DateTime(2027, 12),
          schedules: const [ClassSchedule(id: 3, dayOfWeek: 6, startTime: '08:00', endTime: '10:00')],
          feeOptions: const [FeeOption(id: 5, name: 'Normal', amount: 2000, isDefault: true)],
        ),
      ],
    );

    setUp(() {
      remote = FakeRemote();
      local = FakeLocal()..cache = [saved];
      update = UpdateClass(ClassRepositoryImpl(remote: remote, local: local));
    });

    test('sends the ids and keeps the new copy', () async {
      final edited = TutorClass(id: 7, clientUuid: 'u-7', name: 'Grade 11 Maths (2027)', categories: saved.categories);
      final result = await update(edited);
      expect(result.name, 'Grade 11 Maths (2027)');
      expect(local.cache.single.name, 'Grade 11 Maths (2027)');
      final json = TutorClassModel.toRequestJson(edited, withIds: true);
      final cat = (json['categories'] as List).single as Map;
      expect(cat['id'], 1);
      expect(((cat['schedules'] as List).single as Map)['id'], 3);
      expect(((cat['fee_options'] as List).single as Map)['id'], 5);
      // A new class has no ids
      expect((TutorClassModel.toRequestJson(edited)['categories'] as List).single, isNot(contains('id')));
    });

    test('needs internet, a saved class and the same checks as a new class', () async {
      remote.offline = true;
      expect(() => update(saved), throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)));
      remote.offline = false;
      expect(() => update(TutorClass(clientUuid: 'x', name: 'A', categories: saved.categories)), throwsA(isA<Failure>()));
      expect(() => update(TutorClass(id: 7, clientUuid: 'u-7', name: '', categories: saved.categories)), throwsA(isA<Failure>()));
    });
  });

  test('a class at an institute: your share % is sent, read back, and checked', () {
    final atInstitute = TutorClass(clientUuid: 'u-8', name: 'Institute Maths', categories: draft().categories, tutorPercent: 80);
    expect(TutorClassModel.toRequestJson(atInstitute)['tutor_percent'], 80);
    expect(TutorClassModel.fromJson(TutorClassModel.toJson(atInstitute)).tutorPercent, 80);
    expect(atInstitute.tutorPercentLabel, '80%');
    // An older server or copy without it = 100% the tutor's
    expect(TutorClassModel.fromJson({'id': 1, 'name': 'A', 'categories': []}).tutorPercent, 100);
    expect(CreateClass.validate(draft()), isNull);
    final bad = TutorClass(clientUuid: 'u-9', name: 'A', categories: draft().categories, tutorPercent: 0);
    expect(CreateClass.validate(bad), contains('share'));
  });
}

class _CountingRemote extends FakeRemote {
  int lists = 0;

  @override
  Future<List<TutorClass>> list() {
    lists++;
    return super.list();
  }
}

class _Rejecting extends FakeRemote {
  @override
  Future<TutorClass> create(TutorClass draft) async =>
      throw ApiException('The class name field is required.', statusCode: 422);
}
