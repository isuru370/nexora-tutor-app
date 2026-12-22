// Play Store screenshots of the real screens, with data from the demo server
// (php artisan nexora:demo) saved in screenshots/data/.
//   flutter test screenshots/play_store_test.dart
// Raw screens go to screenshots/out/ (1080 x 1920).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/attendance/presentation/pages/attendance_page.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';
import 'package:nexora_tutor/features/home/presentation/pages/home_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/class_report_page.dart';
import 'package:nexora_tutor/features/schedule/presentation/pages/schedule_page.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_balance_page.dart';
import 'package:nexora_tutor/features/students/data/models/student_model.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_detail_page.dart';

import '../test/attendance_test.dart' show MemoryCache;

const _fonts = '/opt/flutter/bin/cache/artifacts/material_fonts';

Map<String, dynamic> data(String name) => jsonDecode(File('screenshots/data/$name.json').readAsStringSync()) as Map<String, dynamic>;

/// Answers like the server (saved demo responses)
class DemoApi implements ApiClient {
  static final paths = <String>[];

  String _file(String path) {
    final p = path.split('?').first;
    return switch (p) {
      '/me' => 'me',
      '/me/sms' => 'sms',
      '/dashboard' => 'dashboard',
      '/classes' => 'classes',
      '/students' => 'students',
      '/fees' => 'fees',
      '/enrollments' => 'enrollments',
      '/admissions' => 'admissions',
      '/category-types' => 'category-types',
      '/admissions/unpaid' => 'unpaid',
      '/sessions' => 'sessions',
      '/reports/class' => 'report',
      '/reports/fee-summary' => 'fee-summary',
      '/reports/monthly-profit' => 'monthly-profit',
      '/attendance/scan' => 'scan',
      '/students/3/fees' => 'fees3',
      _ when p.endsWith('/fees') => 'fees16',
      _ when p.endsWith('/enrollments') => 'enr16',
      _ when p.endsWith('/admissions') => 'adm16',
      _ => throw ApiException('No demo data for $path'),
    };
  }

  @override
  Future<Map<String, dynamic>> get(String path) async {
    paths.add('GET $path');
    return data(_file(path));
  }

  @override
  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    paths.add('POST $path');
    if (path == '/attendance')
      return {
        'data': {'already_marked': false, 'month_count': 2}
      };
    return data(_file(path));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> loadFonts() async {
  final roboto = ['Regular', 'Medium', 'Bold', 'Black', 'Light'].map((w) => '$_fonts/Roboto-$w.ttf').toList();
  await _font('Roboto', roboto);
  // Text with no font family falls back to the test font: draw it with Roboto
  await _font('FlutterTest', roboto);
  await _font('Ahem', roboto);
  await _font('DejaVuSans', ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf']);
  await _font('MaterialIcons', ['$_fonts/MaterialIcons-Regular.otf']);
  // Whichever cupertino_icons version pub got
  final cupertino = Directory('${Platform.environment['HOME']}/.pub-cache/hosted/pub.dev')
      .listSync()
      .whereType<Directory>()
      .where((d) => d.path.contains('cupertino_icons-'))
      .map((d) => '${d.path}/assets/CupertinoIcons.ttf')
      .where((f) => File(f).existsSync());
  if (cupertino.isNotEmpty) await _font('packages/cupertino_icons/CupertinoIcons', [cupertino.first]);
  await _font(
      'monospace', ['/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf']);
}

void mockPlugins() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'plugins.it_nomads.com/flutter_secure_storage',
    'dev.fluttercommunity.plus/connectivity',
    'flutter_tts',
    'dev.steenbakker.mobile_scanner/scanner/method',
    'dev.fluttercommunity.plus/connectivity_status',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
      if (call.method == 'check') return ['wifi'];
      if (call.method == 'read') return call.arguments['key'] == 'auth_token' ? 'demo' : null;
      // mobile_scanner: camera allowed, a black preview
      if (call.method == 'state') return 1;
      if (call.method == 'request') return true;
      if (call.method == 'start') {
        return {
          'textureId': 0,
          'size': {'width': 1080.0, 'height': 1920.0},
          'currentTorchState': 0,
          'numberOfCameras': 1,
          'handlesCropAndRotation': true,
          'naturalDeviceOrientation': 'PORTRAIT_UP',
          'sensorOrientation': 0
        };
      }
      return null;
    });
  }
  for (final name in [
    'dev.fluttercommunity.plus/connectivity_status',
    'dev.steenbakker.mobile_scanner/scanner/event',
    'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
  ]) {
    messenger.setMockStreamHandler(EventChannel(name), MockStreamHandler.inline(onListen: (_, sink) {}));
  }
  SharedPreferences.setMockInitialValues({});
}

/// flutter test draws text with no font family in its box font: give every
/// text style of the theme Roboto (what Android uses anyway).
ThemeData roboto(ThemeData t) {
  TextStyle? r(TextStyle? s) => s?.copyWith(fontFamily: 'Roboto', fontFamilyFallback: const ['DejaVuSans']);
  ButtonStyle? b(ButtonStyle? s) =>
      s?.copyWith(textStyle: WidgetStatePropertyAll(r(s.textStyle?.resolve({})) ?? const TextStyle(fontFamily: 'Roboto')));
  final input = t.inputDecorationTheme;
  return t.copyWith(
    textTheme: t.textTheme.apply(fontFamily: 'Roboto', fontFamilyFallback: const ['DejaVuSans']),
    primaryTextTheme: t.primaryTextTheme.apply(fontFamily: 'Roboto'),
    appBarTheme:
        t.appBarTheme.copyWith(titleTextStyle: r(t.appBarTheme.titleTextStyle), toolbarTextStyle: r(t.appBarTheme.toolbarTextStyle)),
    listTileTheme: t.listTileTheme.copyWith(
      titleTextStyle: r(t.listTileTheme.titleTextStyle),
      subtitleTextStyle: r(t.listTileTheme.subtitleTextStyle),
      leadingAndTrailingTextStyle: r(t.listTileTheme.leadingAndTrailingTextStyle),
    ),
    inputDecorationTheme: input.copyWith(
      labelStyle: r(input.labelStyle),
      floatingLabelStyle: r(input.floatingLabelStyle),
      hintStyle: r(input.hintStyle),
      helperStyle: r(input.helperStyle),
      errorStyle: r(input.errorStyle),
    ),
    filledButtonTheme: FilledButtonThemeData(style: b(t.filledButtonTheme.style)),
    elevatedButtonTheme: ElevatedButtonThemeData(style: b(t.elevatedButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: b(t.outlinedButtonTheme.style)),
    textButtonTheme: TextButtonThemeData(style: b(t.textButtonTheme.style)),
    floatingActionButtonTheme: t.floatingActionButtonTheme.copyWith(extendedTextStyle: r(t.floatingActionButtonTheme.extendedTextStyle)),
    dialogTheme:
        t.dialogTheme.copyWith(titleTextStyle: r(t.dialogTheme.titleTextStyle), contentTextStyle: r(t.dialogTheme.contentTextStyle)),
    snackBarTheme: t.snackBarTheme.copyWith(contentTextStyle: r(t.snackBarTheme.contentTextStyle)),
    chipTheme: t.chipTheme.copyWith(labelStyle: r(t.chipTheme.labelStyle)),
  );
}

final _shot = GlobalKey();
final _nav = GlobalKey<NavigatorState>();

late Session session;

Future<void> start(WidgetTester tester, Widget Function() home) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  await sl.reset();
  sl.allowReassignment = true;
  initDependencies();
  sl.registerLazySingleton<ApiClient>(() => DemoApi());
  sl.registerLazySingleton<LocalCache>(() => MemoryCache());
  session = SessionModel.fromJson(data('me'));
  sl<AuthCubit>().loggedIn(session);

  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider<AuthCubit>(create: (_) => sl<AuthCubit>()),
      BlocProvider(lazy: false, create: (_) => sl<ClassesCubit>()..load()),
      BlocProvider(lazy: false, create: (_) => sl<StudentsCubit>()..load()),
    ],
    child: RepaintBoundary(
      key: _shot,
      child: MaterialApp(
          navigatorKey: _nav,
          debugShowCheckedModeBanner: false,
          theme: roboto(AppTheme.light()),
          builder: (context, child) => DefaultTextStyle.merge(style: const TextStyle(fontFamily: 'Roboto'), child: child!),
          home: home()),
    ),
  ));
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> save(WidgetTester tester, String name) async {
  await settle(tester);
  await tester.runAsync(() async {
    final boundary = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.75);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory('screenshots/out').createSync(recursive: true);
    File('screenshots/out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> open(WidgetTester tester, Widget page) async {
  _nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => page));
  await settle(tester);
}

void main() {
  setUpAll(() async {
    mockPlugins();
    await loadFonts();
  });
  tearDownAll(() => stdout.writeln(DemoApi.paths.toSet().join('\n')));

  testWidgets('dashboard', (tester) async {
    await start(tester, () => HomePage(session: session));
    await save(tester, '1-dashboard');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await save(tester, '2-dashboard-money');
  });

  testWidgets('attendance', (tester) async {
    await start(tester, () => const AttendancePage());
    await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'SA016');
    await tester.tap(find.text('Check'));
    await save(tester, '3-attendance');
  });

  testWidgets('class fees', (tester) async {
    final student = StudentModel.fromJson(data('student3'));
    await start(tester, () => ClassFeesPage(student: student, pickUnpaid: true));
    await save(tester, '4-class-fees');
  });

  testWidgets('report', (tester) async {
    await start(tester, () => HomePage(session: session));
    await open(tester, const ClassReportPage(categoryId: 15));
    await save(tester, '5-report');
  });

  testWidgets('students', (tester) async {
    await start(tester, () => HomePage(session: session));
    await tester.tap(find.byTooltip('Open navigation menu'));
    await settle(tester);
    await tester.tap(find.text('Students').last);
    await save(tester, '6-students');
  });

  testWidgets('student', (tester) async {
    final student = StudentModel.fromJson(data('scan')['student'] as Map<String, dynamic>);
    await start(tester, () => StudentDetailPage(student: student));
    await save(tester, '7-student');
  });

  testWidgets('schedule', (tester) async {
    await start(tester, () => const SchedulePage());
    await save(tester, '8-schedule');
  });

  testWidgets('sms balance', (tester) async {
    await start(tester, () => const SmsBalancePage());
    await tester.enterText(find.byType(TextField), '1000');
    await save(tester, '9-sms-balance');
  });
}
