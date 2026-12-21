import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/reminders/domain/usecases/reminder_usecases.dart';

/// Settings: "Morning reminder" on / off (this phone)
class ClassReminderSwitch extends StatefulWidget {
  const ClassReminderSwitch({super.key});

  @override
  State<ClassReminderSwitch> createState() => _ClassReminderSwitchState();
}

class _ClassReminderSwitchState extends State<ClassReminderSwitch> {
  bool? _on;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    sl<GetClassRemindersOn>()().then((v) {
      if (mounted) setState(() => _on = v);
    });
  }

  Future<void> _set(bool on) async {
    setState(() => (_busy = true, _on = on));
    final messenger = ScaffoldMessenger.of(context);
    try {
      final allowed = await sl<SetClassReminders>()(on);
      if (!allowed && mounted) {
        setState(() => _on = false);
        messenger.showSnackBar(const SnackBar(
          content: Text('Notifications are not allowed. Turn them on in the phone settings for Nexora Tutor.'),
        ));
      }
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      key: const Key('class-reminders'),
      secondary: const Icon(Icons.notifications_active_outlined),
      title: const Text('Morning reminder', style: TextStyle(fontWeight: FontWeight.w600)),
      subtitle: const Text('7:00 AM on a day with classes: the classes of the day'),
      value: _on ?? false,
      onChanged: _on == null || _busy ? null : _set,
    );
  }
}
