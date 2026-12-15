import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/voice/attendance_voice.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../../sms_sender/presentation/pages/sms_sender_page.dart';

/// Tutor settings (same as the old system):
///   Attendance time, Voice (this phone), SMS to parents, Print receipts.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _voice = AttendanceVoice.instance;

  bool _busy = false;
  bool _voiceOn = true;
  double _voiceRate = AttendanceVoice.defaultRate;

  @override
  void initState() {
    super.initState();
    _loadVoice();
  }

  Future<void> _loadVoice() async {
    final on = await _voice.isEnabled();
    final rate = await _voice.rate();
    if (mounted) {
      setState(() {
        _voiceOn = on;
        _voiceRate = rate;
      });
    }
  }

  Future<void> _save(Map<String, Object> changes) async {
    final auth = context.read<AuthCubit>();
    final current = auth.state.session;
    if (current == null) return;

    setState(() => _busy = true);
    try {
      auth.profileSaved(await sl<SaveSettings>()(current, changes));
    } on Failure catch (f) {
      _toast(f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickMinutes(String key, String title, int current) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text(title),
        children: [
          for (final m in const [0, 15, 30, 45, 60, 90, 120, 180])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, m),
              child: Row(
                children: [
                  Icon(m == current ? Icons.radio_button_checked : Icons.radio_button_off,
                      size: 20, color: AppColors.navy),
                  const SizedBox(width: 12),
                  Text(_minutesText(m)),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked != null && picked != current) await _save({key: picked});
  }

  static String _minutesText(int m) {
    if (m == 0) return '0 minutes';
    if (m % 60 == 0) return m == 60 ? '1 hour' : '${m ~/ 60} hours';
    return m > 60 ? '${m ~/ 60} h ${m % 60} min' : '$m minutes';
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null) return const Scaffold();
    final tenant = session.tenant;
    final s = tenant.settings;
    final hasSender = tenant.hasSenderId;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // ---------------- Attendance ----------------
          const _Heading('Attendance'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: s.attendanceNoTimeLimit,
                  onChanged: _busy ? null : (on) => _save({'attendance_no_time_limit': on}),
                  secondary: const Icon(Icons.all_inclusive),
                  title: const Text('No time limit'),
                  subtitle: const Text('ON: attendance can be marked any time on the class day.'),
                ),
                if (!s.attendanceNoTimeLimit) ...[
                  const Divider(height: 1),
                  ListTile(
                    enabled: !_busy,
                    leading: const Icon(Icons.login),
                    title: const Text('Open before the class'),
                    subtitle: Text(_minutesText(s.attendanceBeforeMinutes)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickMinutes(
                        'attendance_before_minutes', 'Open before the class', s.attendanceBeforeMinutes),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: !_busy,
                    leading: const Icon(Icons.logout),
                    title: const Text('Stay open after the class'),
                    subtitle: Text(_minutesText(s.attendanceAfterMinutes)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickMinutes(
                        'attendance_after_minutes', 'Stay open after the class', s.attendanceAfterMinutes),
                  ),
                ],
              ],
            ),
          ),
          if (!s.attendanceNoTimeLimit)
            _Hint('Example: a 4:00 PM - 6:00 PM class opens at '
                '${_exampleOpen(s)} and closes at ${_exampleClose(s)}.'),

          // ---------------- Students ----------------
          const _Heading('Students'),
          Card(
            child: SwitchListTile(
              value: s.autoInactive,
              onChanged: _busy ? null : (on) => _save({'auto_inactive': on}),
              secondary: const Icon(Icons.person_off_outlined),
              title: const Text('Inactive after 60 days'),
              subtitle: const Text('A student who does not come for 60 days becomes inactive (not deleted). '
                  'Scanning the card makes them active again.'),
            ),
          ),

          // ---------------- Voice ----------------
          const _Heading('Voice'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: _voiceOn,
                  onChanged: (on) async {
                    await _voice.setEnabled(on);
                    setState(() => _voiceOn = on);
                  },
                  secondary: Icon(_voiceOn ? Icons.volume_up_outlined : Icons.volume_off_outlined),
                  title: const Text('Speak after a scan'),
                  subtitle: const Text('Says the name, then "පැමිණීම සටහන් කළා".'),
                ),
                if (_voiceOn) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        const Text('Speed'),
                        Expanded(
                          child: Slider(
                            value: _voiceRate,
                            min: 0.3,
                            max: 0.7,
                            divisions: 4,
                            label: _rateText(_voiceRate),
                            onChanged: (v) => setState(() => _voiceRate = v),
                            onChangeEnd: _voice.setRate,
                          ),
                        ),
                        Text(_rateText(_voiceRate), style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await _voice.test();
                          if (!_voice.hasSinhala) {
                            _toast('No Sinhala voice on this phone, so English is used. '
                                'Install Sinhala in "Speech Services by Google".');
                          }
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Test'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const _Hint('Voice settings are for this phone only.'),

          // ---------------- SMS ----------------
          const _Heading('SMS to parents'),
          Card(
            child: Column(
              children: [
                _smsSwitch('sms_receipts', 'Receipts', Icons.receipt_long_outlined, s.smsReceipts, hasSender),
                const Divider(height: 1),
                _smsSwitch('sms_attendance', 'Attendance', Icons.how_to_reg_outlined, s.smsAttendance, hasSender),
                const Divider(height: 1),
                _smsSwitch('sms_class_fee', 'Class fees', Icons.payments_outlined, s.smsClassFee, hasSender),
                const Divider(height: 1),
                _smsSwitch('sms_schedule', 'Class day changes', Icons.event_note_outlined, s.smsSchedule, hasSender),
                if (!hasSender)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
                        ),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Get an SMS Sender ID'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _Hint(hasSender
              ? 'Sent in your name: ${tenant.smsSenderName}'
              : 'Locked: you need an approved SMS Sender ID.'),

          // ---------------- Print ----------------
          const _Heading('Receipts'),
          Card(
            child: SwitchListTile(
              value: s.printReceipts,
              onChanged: _busy ? null : (on) => _save({'print_receipts': on}),
              secondary: const Icon(Icons.print_outlined),
              title: const Text('Print receipts'),
              subtitle: const Text('ON: every receipt prints on the Bluetooth printer.'),
            ),
          ),
          const _Hint('Changing these settings (except voice) needs internet.'),
        ],
      ),
    );
  }

  Widget _smsSwitch(String key, String title, IconData icon, bool value, bool hasSender) =>
      SwitchListTile(
        value: hasSender && value,
        onChanged: _busy || !hasSender ? null : (on) => _save({key: on}),
        secondary: Icon(hasSender ? icon : Icons.lock_outline),
        title: Text(title),
      );

  static String _rateText(double r) => switch (r) {
        <= 0.35 => 'Slow',
        <= 0.45 => 'Bit slow',
        <= 0.55 => 'Normal',
        <= 0.65 => 'Bit fast',
        _ => 'Fast',
      };

  static String _exampleOpen(TutorSettings s) => _clock(16 * 60 - s.attendanceBeforeMinutes);
  static String _exampleClose(TutorSettings s) => _clock(18 * 60 + s.attendanceAfterMinutes);

  static String _clock(int minutes) {
    final m = minutes.clamp(0, 24 * 60 - 1);
    final h = m ~/ 60, min = m % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${min.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
      );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      );
}
