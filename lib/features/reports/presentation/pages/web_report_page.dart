import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/core/files/report_files.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';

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

  /// A page is loading: first open, or a filter changed (month, class ...)
  bool _pageLoading = true;
  bool _saving = false;
  String? _step;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => (_error = null, _web = null, _pageLoading = true));
    try {
      final url = await sl<GetWebReportUrl>()(widget.path);
      final web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(AppColors.background)
        ..setNavigationDelegate(NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => (_pageLoading = true, _progress = 0));
          },
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _pageLoading = false);
          },
          onWebResourceError: (e) {
            if (e.isForMainFrame == true && mounted) setState(() => _error = 'The page could not open. Check the internet and try again.');
          },
        ))
        ..loadRequest(Uri.parse(url));
      if (mounted) setState(() => _web = web);
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  /// The report page open now (its filters too), e.g. /reports/summary?month=2026-12
  Future<String> _openPage() async {
    final url = await _web?.currentUrl();
    final u = url == null ? null : Uri.tryParse(url);
    if (u == null || u.path.startsWith('/app/open')) return widget.path;
    return u.hasQuery ? '${u.path}?${u.query}' : u.path;
  }

  /// What is happening now (shown on the screen while a file is made)
  void _stepTo(String text) {
    debugPrint('REPORT FILE: $text');
    if (mounted) setState(() => _step = text);
  }

  Future<void> _file(String action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    var step = '';
    try {
      step = 'Getting the report';
      _stepTo('$step…');
      final page = await _openPage();
      final format = action == 'excel' ? 'xlsx' : 'pdf';
      if (format == 'pdf') {
        step = 'Making the PDF';
        _stepTo('$step…');
      }
      // The server sends the finished file (PDF made there with Chrome)
      final f = await sl<GetReportFile>()(page, format, fallbackName: safeFileName(widget.title));
      debugPrint('REPORT FILE: got ${f.bytes.length} bytes');
      final bytes = f.bytes;
      final name = f.name;
      final mime = f.mime;

      step = switch (action) { 'save' => 'Opening print', 'image' => 'Making the pictures', _ => 'Opening share' };
      _stepTo('$step…');
      // The spinner stops here; the share / print screen stays open as long as needed
      if (mounted) setState(() => _saving = false);
      if (action == 'save') {
        await printOrSavePdf(Uint8List.fromList(bytes), name.replaceAll('.pdf', ''));
      } else if (action == 'image') {
        await sharePdfAsImages(Uint8List.fromList(bytes), name.replaceAll('.pdf', ''), text: widget.title);
      } else {
        await shareFile(bytes, name, mime, text: widget.title);
      }
    } on Failure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on TimeoutException {
      messenger.showSnackBar(SnackBar(content: Text('$step took too long. Please try again.')));
    } catch (e) {
      debugPrint('REPORT FILE: $step failed: $e');
      messenger.showSnackBar(SnackBar(content: Text('$step failed: $e'), duration: const Duration(seconds: 8)));
    } finally {
      if (mounted) setState(() => (_saving = false, _step = null));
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
                PopupMenuItem(value: 'image', child: ListTile(leading: Icon(Icons.image_outlined), title: Text('Share as picture'))),
                PopupMenuItem(value: 'save', child: ListTile(leading: Icon(Icons.print_outlined), title: Text('Save / print PDF'))),
                PopupMenuItem(value: 'excel', child: ListTile(leading: Icon(Icons.table_view_outlined), title: Text('Share Excel'))),
              ],
            ),
          IconButton(tooltip: 'Reload', onPressed: _open, icon: const Icon(Icons.refresh)),
        ],
        bottom: _step != null
            ? PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: Container(
                  height: 28,
                  alignment: Alignment.center,
                  color: AppColors.cyanLight,
                  child: Text(_step!, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              )
            : web != null && _progress < 100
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
          : Stack(children: [
              if (web != null) Positioned.fill(child: WebViewWidget(controller: web)),
              // Loading the report: say so (the page can take a few seconds)
              if (web == null || _pageLoading)
                Positioned.fill(child: _Loading(progress: web == null ? null : _progress, title: widget.title)),
            ]),
    );
  }
}

/// "Loading the report…" over the page
class _Loading extends StatelessWidget {
  const _Loading({required this.progress, required this.title});

  /// 0..100, null = still getting the link
  final int? progress;
  final String title;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: 44, height: 44, child: CircularProgressIndicator(strokeWidth: 3.5)),
          const SizedBox(height: 18),
          Text('Loading $title…',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 6),
          Text(
            progress == null || progress == 0 ? 'Please wait a moment' : '$progress%',
            style: const TextStyle(color: AppColors.muted),
          ),
        ]),
      ),
    );
  }
}
