import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/image_pick.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/widgets/auth_image.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../auth/domain/entities/profile_form.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../widgets/tag_input.dart';
import '../../../sms_sender/presentation/pages/sms_sender_page.dart';
import 'email_verify_page.dart';

/// The tutor profile. First time (stage "profile") it is the whole screen
/// and saving sends it to Nexora; later it opens from the drawer.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.session});

  final Session session;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _subjectIdeas = ['Maths', 'Science', 'English', 'Sinhala', 'ICT', 'Commerce'];
  static const _gradeIdeas = ['6', '7', '8', '9', '10', '11', 'A/L'];

  late final _name = TextEditingController(text: widget.session.user.name);
  late final _business = TextEditingController(text: widget.session.tenant.name);
  late final _email = TextEditingController(text: widget.session.user.email);
  late final _whatsapp = TextEditingController(text: _local(widget.session.user.whatsapp));
  late final _address = TextEditingController(text: widget.session.tenant.address);
  late final _town = TextEditingController(text: widget.session.tenant.town);
  late List<String> _subjects = [...widget.session.tenant.subjects];
  late List<String> _grades = [...widget.session.tenant.grades];

  bool _saving = false;
  bool _uploading = false;
  String? _error;

  bool get _firstTime => widget.session.stage == TutorStage.profile;

  @override
  void dispose() {
    for (final c in [_name, _business, _email, _whatsapp, _address, _town]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _local(String? mobile) =>
      mobile == null || mobile.length != 11 ? (mobile ?? '') : '0${mobile.substring(2)}';

  Session _current(BuildContext context) => context.watch<AuthCubit>().state.session ?? widget.session;

  void _snack(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _image({required bool logo, required bool hasOne}) async {
    final picked = await pickImage(context, canRemove: hasOne, maxSide: logo ? 600 : 480);
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final base64 = picked is ImagePicked ? picked.base64 : null;
      final session = logo ? await sl<SetLogo>()(base64) : await sl<SetPhoto>()(base64);
      if (!mounted) return;
      context.read<AuthCubit>().profileSaved(session);
    } on Failure catch (f) {
      _snack(f.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final session = await sl<UpdateProfile>()(ProfileForm(
        name: _name.text,
        businessName: _business.text,
        email: _email.text,
        whatsapp: _whatsapp.text,
        address: _address.text,
        town: _town.text,
        subjects: _subjects,
        grades: _grades,
      ));
      if (!mounted) return;

      final cubit = context.read<AuthCubit>();
      cubit.profileSaved(session);

      if (!_firstTime && Navigator.canPop(context)) {
        _snack('Profile saved.');
        Navigator.pop(context);
      }
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _current(context);
    final user = session.user;
    final tenant = session.tenant;

    return Scaffold(
      appBar: AppBar(
        title: Text(_firstTime ? 'Your profile' : 'My profile'),
        actions: [
          if (_firstTime)
            TextButton(
              onPressed: () => context.read<AuthCubit>().logout(),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Log out'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (_firstTime) ...[
            const BrandHeader(
              title: 'Tell us about your classes',
              subtitle: 'After you save, Nexora checks your profile and approves your account.',
            ),
            const SizedBox(height: 24),
          ],

          // Photo + logo
          Row(
            children: [
              Expanded(
                child: _ImageTile(
                  label: 'Profile photo',
                  url: user.photoUrl,
                  round: true,
                  busy: _uploading,
                  onTap: () => _image(logo: false, hasOne: user.photoUrl != null),
                ),
              ),
              if (user.isOwner)
                Expanded(
                  child: _ImageTile(
                    label: 'Class logo',
                    url: tenant.logoUrl,
                    round: false,
                    busy: _uploading,
                    onTap: () => _image(logo: true, hasOne: tenant.logoUrl != null),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),

          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 14),
          if (user.isOwner) ...[
            TextField(
              controller: _business,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Class name students know',
                hintText: 'Saman Sir Maths',
                prefixIcon: Icon(Icons.school_outlined),
              ),
            ),
            const SizedBox(height: 14),
          ],
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Mobile (login)', prefixIcon: Icon(Icons.phone_iphone)),
            child: Text(Phone.display(user.mobile)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'you@example.com',
              prefixIcon: const Icon(Icons.mail_outline),
              suffixIcon: (user.email ?? '').isEmpty
                  ? null
                  : Icon(
                      user.emailVerified ? Icons.verified : Icons.error_outline,
                      color: user.emailVerified ? AppColors.success : Colors.orange,
                    ),
              helperText: user.needsEmailCheck ? 'Not verified yet' : null,
            ),
          ),
          if (user.needsEmailCheck && !_firstTime) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => EmailVerifyPage(email: user.email!)),
                ),
                icon: const Icon(Icons.mark_email_read_outlined),
                label: const Text('Verify email now'),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _whatsapp,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')), LengthLimitingTextInputFormatter(15)],
            decoration: const InputDecoration(
              labelText: 'WhatsApp (optional)',
              hintText: '077 123 4567',
              prefixIcon: Icon(Icons.chat_outlined),
            ),
          ),
          if (user.isOwner) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _address,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Address (optional)', prefixIcon: Icon(Icons.home_outlined)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _town,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Town (optional)',
                hintText: 'Gampaha',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
            ),
            const SizedBox(height: 20),
            TagInput(
              label: 'Subjects you teach',
              values: _subjects,
              hint: 'Type a subject',
              suggestions: _subjectIdeas,
              onChanged: (v) => setState(() => _subjects = v),
            ),
            const SizedBox(height: 20),
            TagInput(
              label: 'Grades you teach',
              values: _grades,
              hint: 'Type a grade',
              chipPrefix: 'Grade ',
              suggestions: _gradeIdeas,
              onChanged: (v) => setState(() => _grades = v),
            ),
          ],
          const SizedBox(height: 24),
          if (_error != null) ...[
            ErrorBox(_error!),
            const SizedBox(height: 12),
          ],
          LoadingButton(
            label: _firstTime ? 'Save and send to Nexora' : 'Save profile',
            loading: _saving,
            onPressed: _save,
          ),

          if (user.isOwner && !_firstTime) ...[
            const SizedBox(height: 32),
            // SMS sender ID: own page (approved tutors)
            if (session.stage == TutorStage.ready)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: AppColors.border),
                ),
                tileColor: Colors.white,
                leading: const Icon(Icons.sms_outlined, color: AppColors.navy),
                title: const Text('SMS Sender ID', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                subtitle: Text(senderStatusLabel(session.tenant)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
                ),
              ),
          ],

          // Delete my account (Google Play rule)
          if (!_firstTime && user.isOwner) ...[
            const SizedBox(height: 28),
            _DeleteAccount(tenant: tenant),
          ],
        ],
      ),
    );
  }
}

/// Ask Nexora to delete the account and all its data (or cancel that)
class _DeleteAccount extends StatefulWidget {
  const _DeleteAccount({required this.tenant});

  final SessionTenant tenant;

  @override
  State<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends State<_DeleteAccount> {
  bool _busy = false;

  Future<void> _run(Future<Session> Function() call, String done) async {
    final auth = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      auth.profileSaved(await call());
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ask() async {
    final reason = TextEditingController();
    final typed = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Delete my account?'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(
                'Nexora will delete your account and ALL its data within 30 days: classes, students, photos, '
                'attendance, fees and receipts. This cannot be undone. You can cancel until then.',
              ),
              const SizedBox(height: 12),
              TextField(controller: reason, maxLength: 255, decoration: const InputDecoration(labelText: 'Why? (optional)')),
              TextField(
                controller: typed,
                onChanged: (_) => setDialog(() {}),
                decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: typed.text.trim().toUpperCase() == 'DELETE' ? () => Navigator.pop(context, true) : null,
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    if (yes == true && mounted) {
      await _run(() => sl<RequestAccountDeletion>()(reason: reason.text), 'Sent to Nexora. Your account will be deleted within 30 days.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final asked = widget.tenant.deletionRequestedAt;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Delete my account', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
        const SizedBox(height: 4),
        Text(
          asked == null
              ? 'Deletes your account and all its data for good.'
              : 'You asked on ${asked.day}/${asked.month}/${asked.year}. Nexora deletes everything within 30 days.',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        if (_busy)
          const LinearProgressIndicator(minHeight: 2)
        else if (asked == null)
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
            onPressed: _ask,
            child: const Text('Delete my account…'),
          )
        else
          OutlinedButton(
            onPressed: () => _run(() => sl<RequestAccountDeletion>().cancel(), 'The delete request was cancelled.'),
            child: const Text('Cancel the request'),
          ),
      ]),
    );
  }
}

/// Photo / logo box: tap to change.
class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.label,
    required this.url,
    required this.round,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final String? url;
  final bool round;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(round ? 60 : 20);

    return Column(
      children: [
        GestureDetector(
          onTap: busy ? null : onTap,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: radius,
                child: Container(
                  width: 104,
                  height: 104,
                  color: AppColors.cyanLight,
                  padding: round ? EdgeInsets.zero : const EdgeInsets.all(6),
                  child: AuthImage(
                    url: url,
                    fit: round ? BoxFit.cover : BoxFit.contain,
                    placeholder: Icon(
                      round ? Icons.person_outline : Icons.image_outlined,
                      size: 44,
                      color: AppColors.cyanDark,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                  child: busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.photo_camera, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}
