import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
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
  late final _sender = TextEditingController(
    text: widget.session.tenant.smsSenderStatus == 'rejected' ? '' : widget.session.tenant.smsSenderName,
  );
  late List<String> _subjects = [...widget.session.tenant.subjects];
  late List<String> _grades = [...widget.session.tenant.grades];

  bool _saving = false;
  bool _uploading = false;
  bool _requesting = false;
  String? _error;

  bool get _firstTime => widget.session.stage == TutorStage.profile;

  @override
  void dispose() {
    for (final c in [_name, _business, _email, _whatsapp, _address, _town, _sender]) {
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

  Future<void> _requestSender() async {
    FocusScope.of(context).unfocus();
    setState(() => _requesting = true);
    try {
      final session = await sl<RequestSmsSender>()(_sender.text);
      if (!mounted) return;
      context.read<AuthCubit>().profileSaved(session);
      _snack('Sent to Nexora. We will contact you about the payment.');
    } on Failure catch (f) {
      _snack(f.message);
    } finally {
      if (mounted) setState(() => _requesting = false);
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
            TextButton(onPressed: () => context.read<AuthCubit>().logout(), child: const Text('Log out')),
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
            _SenderCard(
              session: session,
              controller: _sender,
              busy: _requesting,
              onRequest: _requestSender,
            ),
          ],
        ],
      ),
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

/// SMS sender name: prices, status and the request.
class _SenderCard extends StatelessWidget {
  const _SenderCard({
    required this.session,
    required this.controller,
    required this.busy,
    required this.onRequest,
  });

  final Session session;
  final TextEditingController controller;
  final bool busy;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final tenant = session.tenant;
    final pricing = session.smsPricing;
    final money = NumberFormat('#,##0.00');
    String price(double? v) => v == null ? 'Ask Nexora' : 'Rs. ${money.format(v)}';

    final (String, Color)? status = switch (tenant.smsSenderStatus) {
      'requested' => ('Waiting for Nexora', Colors.orange),
      'approved' => ('Active', AppColors.success),
      'rejected' => ('Not approved', AppColors.danger),
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('SMS sender name', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.navy)),
              ),
              if (status != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: status.$2.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${tenant.smsSenderName} · ${status.$1}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: status.$2),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Parents see this name instead of a number when your SMS arrive (e.g. SamanMaths).',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                _PriceRow('Sender name (one time)', price(pricing.senderIdFee)),
                _PriceRow('English SMS (160 letters)', price(pricing.englishRate)),
                _PriceRow('Sinhala / Tamil SMS (70 letters)', price(pricing.sinhalaRate)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'A longer message is sent as 2 or more SMS and costs that many times.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            maxLength: 11,
            decoration: const InputDecoration(hintText: 'SamanMaths', counterText: '', isDense: true),
          ),
          const SizedBox(height: 10),
          LoadingButton(
            label: tenant.smsSenderStatus == 'none' ? 'Ask for this name' : 'Ask again',
            loading: busy,
            onPressed: onRequest,
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.navy))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        ],
      ),
    );
  }
}
