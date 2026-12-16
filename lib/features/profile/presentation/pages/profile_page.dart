import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/image_pick.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/profile/data/models/profile_form.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/profile/presentation/widgets/tag_input.dart';
import 'package:nexora_tutor/features/profile/presentation/widgets/profile_delete_account.dart';
import 'package:nexora_tutor/features/profile/presentation/widgets/profile_email_field.dart';
import 'package:nexora_tutor/features/profile/presentation/widgets/profile_image_tile.dart';
import 'package:nexora_tutor/features/profile/presentation/widgets/profile_sender_tile.dart';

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
                child: ProfileImageTile(
                  label: 'Profile photo',
                  url: user.photoUrl,
                  round: true,
                  busy: _uploading,
                  onTap: () => _image(logo: false, hasOne: user.photoUrl != null),
                ),
              ),
              if (user.isOwner)
                Expanded(
                  child: ProfileImageTile(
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
          ProfileEmailField(controller: _email, user: user, canVerify: !_firstTime),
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
            if (session.stage == TutorStage.ready) ProfileSenderTile(session: session),
          ],

          // Delete my account (Google Play rule)
          if (!_firstTime && user.isOwner) ...[
            const SizedBox(height: 28),
            ProfileDeleteAccount(tenant: tenant),
          ],
        ],
      ),
    );
  }
}

