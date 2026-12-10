import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

/// Runs [onSync] by itself when:
///  - the phone gets internet again (Wi-Fi / mobile data comes back)
///  - the app comes back to the screen
///  - every [interval] while the app is open (catches "Wi-Fi but no internet")
///
/// Wrap the logged-in screens with it; [onSync] sends everything saved
/// offline (classes now, attendance and payments later) to the server.
class AutoSync extends StatefulWidget {
  const AutoSync({
    super.key,
    required this.onSync,
    required this.child,
    this.interval = const Duration(minutes: 2),
  });

  final Future<void> Function() onSync;
  final Widget child;
  final Duration interval;

  @override
  State<AutoSync> createState() => _AutoSyncState();
}

class _AutoSyncState extends State<AutoSync> {
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  AppLifecycleListener? _lifecycle;
  Timer? _timer;

  bool _wasOffline = false;
  bool _running = false;

  @override
  void initState() {
    super.initState();

    _connectivity = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online && _wasOffline) _sync();
      _wasOffline = !online;
    });

    _lifecycle = AppLifecycleListener(onResume: _sync);

    _timer = Timer.periodic(widget.interval, (_) => _sync());
  }

  @override
  void dispose() {
    _connectivity?.cancel();
    _lifecycle?.dispose();
    _timer?.cancel();
    super.dispose();
  }

  /// One sync at a time
  Future<void> _sync() async {
    if (_running || !mounted) return;
    _running = true;
    try {
      await widget.onSync();
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
