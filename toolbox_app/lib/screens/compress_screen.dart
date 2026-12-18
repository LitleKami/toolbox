import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import '../widgets/file_helpers.dart';
import '../widgets/result_card.dart';

class CompressScreen extends StatefulWidget {
  const CompressScreen({super.key});
  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen> {
  bool _busy = false;
  String? _status;
  File? _resultFile;
  int? _originalSize;
  double _quality = 60; // used for images (0-100) and mapped to CRF for video

  static const _imageExts = ['jpg', 'jpeg', 'png', 'webp'];
  static const _videoExts = ['mp4', 'mov', 'mkv', '3gp'];

  Future<void> _pickAndCompress() async {
    final granted = await FileHelpers.requestMediaPermissions();
    if (!granted) {
      _showSnack('Permission needed to access files.');
      return;
    }

    final file = await FileHelpers.pickFile([..._imageExts, ..._videoExts]);
    if (file == null || file.path == null) return;

    final ext = file.extension?.toLowerCase() ?? '';
    setState(() {
      _busy = true;
      _resultFile = null;
      _originalSize = File(file.path!).lengthSync();
      _status = 'Compressing...';
    });

    try {
      if (_imageExts.contains(ext)) {
        await _compressImage(file.path!);
      } else if (_videoExts.contains(ext)) {
        await _compressVideo(file.path!);
      } else {
        _showSnack('Unsupported file type.');
      }
    } catch (e) {
      _showSnack('Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _compressImage(String inputPath) async {
    final outDir = await FileHelpers.outputDir();
    final outPath =
        '${outDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final result = await FlutterImageCompress.compressAndGetFile(
      inputPath,
      outPath,
      quality: _quality.toInt(),
      keepExif: false,
    );

    if (result != null) {
      setState(() {
        _resultFile = File(result.path);
        _status = null;
      });
    } else {
      _showSnack('Compression failed.');
    }
  }

  Future<void> _compressVideo(String inputPath) async {
    final outDir = await FileHelpers.outputDir();
    final outPath =
        '${outDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.mp4';

    // CRF (Constant Rate Factor): lower = better quality/larger file.
    // Map our 0-100 "quality" slider to a sensible CRF range (18-35).
    final crf = (18 + (100 - _quality) * 0.17).round();

    final session = await FFmpegKit.execute(
      '-i "$inputPath" -vcodec libx264 -crf $crf -preset veryfast -acodec aac -b:a 128k "$outPath"',
    );
    final returnCode = await session.getReturnCode();

    if (ReturnCode.isSuccess(returnCode)) {
      setState(() {
        _resultFile = File(outPath);
        _status = null;
      });
    } else {
      final logs = await session.getFailStackTrace();
      _showSnack('Video compression failed. ${logs ?? ""}');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reduce File Size')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pick an image or video. Lower quality = smaller file.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Quality'),
                  Expanded(
                    child: Slider(
                      value: _quality,
                      min: 10,
                      max: 95,
                      divisions: 17,
                      label: _quality.toInt().toString(),
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _quality = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy ? null : _pickAndCompress,
                icon: const Icon(Icons.file_open),
                label: const Text('Pick File & Compress'),
              ),
              const SizedBox(height: 16),
              if (_busy)
                Column(
                  children: [
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(_status ?? 'Working...'),
                  ],
                ),
              if (_resultFile != null)
                ResultCard(
                  file: _resultFile!,
                  subtitle: _originalSize != null
                      ? '${FileHelpers.humanFileSize(_originalSize!)} → '
                          '${FileHelpers.humanFileSize(_resultFile!.lengthSync())}'
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
