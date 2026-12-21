import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/files/report_files.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_report_card.dart';

/// The month's report as a picture: see it, then share it (WhatsApp ...)
class StudentReportSharePage extends StatefulWidget {
  const StudentReportSharePage({super.key, required this.student, required this.history});

  final Student student;
  final StudentHistory history;

  @override
  State<StudentReportSharePage> createState() => _StudentReportSharePageState();
}

class _StudentReportSharePageState extends State<StudentReportSharePage> {
  final _card = GlobalKey();
  bool _busy = false;

  /// The card as a PNG (3x: sharp on any phone)
  Future<List<int>> _png() async {
    final boundary = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final name = safeFileName('${widget.student.initialName} ${widget.history.monthLabel}');
      await shareFile(await _png(), '$name.png', 'image/png',
          text: '${widget.student.initialName} · ${widget.history.monthLabel} report');
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not make the picture. Please try again.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final className = context.read<AuthCubit>().state.session?.tenant.name;
    return Scaffold(
      appBar: AppBar(title: const Text('Share report')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 100),
        child: Center(
          child: FittedBox(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4))],
              ),
              child: RepaintBoundary(
                key: _card,
                child: StudentReportCard(student: widget.student, history: widget.history, className: className),
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('share-report'),
        onPressed: _busy ? null : _share,
        icon: _busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.share),
        label: const Text('Share (WhatsApp)'),
      ),
    );
  }
}
