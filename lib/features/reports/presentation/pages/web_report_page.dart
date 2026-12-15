import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/files/report_files.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';

/// A web report inside the app. The server gives a link that logs in once
/// (POST /web-link); the page opens without the web sidebar. Needs internet.
class WebReportPage extends StatefulWidget {
  const WebReportPage({super.key, required this.title, required this.path});

  final String title;

  /// e.g. /reports/income
  final String path;

  @override
  State<WebReportPage> createState() => _WebReportPageState();
}

class _WebReportPageState extends State<WebReportPage> {
  WebViewController? _web;
  String? _error;
  int _progress = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => (_error = null, _web = null));
    try {
      final json = await sl<ApiClient>().post('/web-link', {'to': widget.path});
      final url = '${ApiConfig.baseUrl}${json['path']}';
      final web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(AppColors.background)
        ..setNavigationDelegate(NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onWebResourceError: (e) {
            if (e.isForMainFrame == true && mounted) setState(() => _error = 'The page could not open. Check the internet and try again.');
          },
        ))
        ..loadRequest(Uri.parse(url));
      if (mounted) setState(() => _web = web);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.statusCode == null ? 'Reports need the internet. Connect and try again.' : e.message);
      }
    }
  }

  /// The report page open now (its filters too), e.g. /reports/summary?month=2026-12
  Future<String> _openPage() async {
    final url = await _web?.currentUrl();
    final u = url == null ? null : Uri.tryParse(url);
    if (u == null || u.path.startsWith('/app/open')) return widget.path;
    return u.hasQuery ? '${u.path}?${u.query}' : u.path;
  }

  Future<void> _file(String action) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final page = await _openPage();
      final format = action == 'excel' ? 'xlsx' : 'pdf';
      final f = await sl<ApiClient>().download('/reports/file?format=$format&to=${Uri.encodeQueryComponent(page)}');

      if (format == 'xlsx') {
        final name = RegExp(r'filename="?([^";]+)"?').firstMatch(f.headers['content-disposition'] ?? '')?.group(1) ??
            '${safeFileName(widget.title)}.xlsx';
        await shareFile(f.bytes, name, 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', text: widget.title);
        return;
      }

      // The print page -> a PDF made on the phone
      final name = f.headers['x-file-name'] ?? safeFileName(widget.title);
      final pdf = await Printing.convertHtml(
        html: utf8.decode(f.bytes),
        baseUrl: ApiConfig.baseUrl,
        format: PdfPageFormat.a4.landscape,
      );
      if (action == 'share') {
        await shareFile(pdf, '$name.pdf', 'application/pdf', text: widget.title);
      } else {
        await printOrSavePdf(pdf, name);
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.statusCode == null ? 'Needs the internet.' : e.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not make the file: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final web = _web;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (web != null && _error == null)
            PopupMenuButton<String>(
              tooltip: 'Share / save',
              icon: const Icon(Icons.ios_share),
              onSelected: _file,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'share', child: ListTile(leading: Icon(Icons.picture_as_pdf_outlined), title: Text('Share PDF'))),
                PopupMenuItem(value: 'save', child: ListTile(leading: Icon(Icons.print_outlined), title: Text('Save / print PDF'))),
                PopupMenuItem(value: 'excel', child: ListTile(leading: Icon(Icons.table_view_outlined), title: Text('Share Excel'))),
              ],
            ),
          IconButton(tooltip: 'Reload', onPressed: _open, icon: const Icon(Icons.refresh)),
        ],
        bottom: web != null && _progress < 100
            ? PreferredSize(preferredSize: const Size.fromHeight(2), child: LinearProgressIndicator(value: _progress / 100, minHeight: 2))
            : null,
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off, size: 40, color: AppColors.muted),
                  const SizedBox(height: 10),
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _open, child: const Text('Try again')),
                ]),
              ),
            )
          : web == null
              ? const Center(child: CircularProgressIndicator())
              : WebViewWidget(controller: web),
    );
  }
}
