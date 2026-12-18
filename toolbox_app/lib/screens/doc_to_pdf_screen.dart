import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import '../widgets/file_helpers.dart';
import '../widgets/result_card.dart';

class DocToPdfScreen extends StatefulWidget {
  const DocToPdfScreen({super.key});
  @override
  State<DocToPdfScreen> createState() => _DocToPdfScreenState();
}

class _DocToPdfScreenState extends State<DocToPdfScreen> {
  bool _busy = false;
  File? _resultFile;

  static const _imageExts = ['jpg', 'jpeg', 'png'];
  static const _textExts = ['txt'];

  Future<void> _pickAndConvert() async {
    final granted = await FileHelpers.requestMediaPermissions();
    if (!granted) {
      _showSnack('Permission needed to access files.');
      return;
    }

    final file =
        await FileHelpers.pickFile([..._imageExts, ..._textExts, 'pdf']);
    if (file == null || file.path == null) return;

    final ext = file.extension?.toLowerCase() ?? '';
    setState(() {
      _busy = true;
      _resultFile = null;
    });

    try {
      if (_imageExts.contains(ext)) {
        await _imageToPdf(file.path!);
      } else if (_textExts.contains(ext)) {
        await _textToPdf(file.path!);
      } else if (ext == 'pdf') {
        _showSnack('That\'s already a PDF.');
      } else {
        _showSnack('Unsupported file type.');
      }
    } catch (e) {
      _showSnack('Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _imageToPdf(String inputPath) async {
    final bytes = await File(inputPath).readAsBytes();
    final image = pw.MemoryImage(bytes);

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (context) => pw.Center(
          child: pw.Image(image, fit: pw.BoxFit.contain),
        ),
      ),
    );

    await _savePdf(doc);
  }

  Future<void> _textToPdf(String inputPath) async {
    final text = await File(inputPath).readAsString();

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(text, style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    await _savePdf(doc);
  }

  Future<void> _savePdf(pw.Document doc) async {
    final outDir = await FileHelpers.outputDir();
    final outPath =
        '${outDir.path}/document_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File(outPath);
    await file.writeAsBytes(await doc.save());
    setState(() => _resultFile = file);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Document to PDF')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Convert an image or plain text file into a PDF. '
                '(Word/Excel documents aren\'t supported on-device.)',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _pickAndConvert,
                icon: const Icon(Icons.file_open),
                label: const Text('Pick File & Convert'),
              ),
              const SizedBox(height: 16),
              if (_busy) const LinearProgressIndicator(),
              if (_resultFile != null) ResultCard(file: _resultFile!),
            ],
          ),
        ),
      ),
    );
  }
}
