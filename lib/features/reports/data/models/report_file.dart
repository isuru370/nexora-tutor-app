/// A report file made by the server (PDF / Excel)
class ReportFile {
  const ReportFile({required this.bytes, required this.name, required this.mime});

  final List<int> bytes;
  final String name;
  final String mime;
}
