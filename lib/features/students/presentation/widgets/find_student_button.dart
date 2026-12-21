import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/students/presentation/pages/student_detail_page.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_picker_page.dart';

/// Top bar QR button: scan the card (or type the number) and open the
/// student's page. Closing the camera leaves a search list.
class FindStudentButton extends StatelessWidget {
  const FindStudentButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('find-student'),
      tooltip: 'Find a student',
      icon: const Icon(Icons.qr_code_scanner),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => StudentPickerPage(title: 'Find a student', open: (s) => StudentDetailPage(student: s)),
        ),
      ),
    );
  }
}
