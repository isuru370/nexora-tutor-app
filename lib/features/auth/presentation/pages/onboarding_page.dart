import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../domain/entities/session.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../bloc/auth_cubit.dart';

/// First login: the teacher's name and the name students know them by.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.session});

  final Session session;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.session.user.name);
  late final _business = TextEditingController(text: widget.session.tenant.name);
  late final _subject = TextEditingController(text: widget.session.tenant.subject);

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _business.dispose();
    _subject.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final session = await sl<UpdateProfile>()(
            name: _name.text.trim(),
            businessName: _business.text.trim(),
            subject: _subject.text.trim(),
          );
      if (!mounted) return;
      context.read<AuthCubit>().profileSaved(session);
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = f.message;
      });
    }
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Please fill this in.' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: _saving ? null : () => context.read<AuthCubit>().logout(),
            child: const Text('Log out'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BrandHeader(
                  title: 'Tell us about you',
                  subtitle: 'Your students and parents will see these names in SMS and receipts.',
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Your name',
                    hintText: 'Saman Perera',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: _required,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _business,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Class name students know',
                    hintText: 'Saman Sir Maths',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  validator: _required,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _subject,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Subject (optional)',
                    hintText: 'Mathematics',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 24),
                if (_error != null) ...[
                  ErrorBox(_error!),
                  const SizedBox(height: 16),
                ],
                LoadingButton(label: 'Continue', loading: _saving, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
