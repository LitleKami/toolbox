import 'dart:io';
import 'package:flutter/material.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import '../widgets/file_helpers.dart';
import '../widgets/result_card.dart';

class Mp4ToMp3Screen extends StatefulWidget {
  const Mp4ToMp3Screen({super.key});
  @override
  State<Mp4ToMp3Screen> createState() => _Mp4ToMp3ScreenState();
}

class _Mp4ToMp3ScreenState extends State<Mp4ToMp3Screen> {
  bool _busy = false;
  File? _resultFile;

  Future<void> _pickAndConvert() async {
    final granted = await FileHelpers.requestMediaPermissions();
    if (!granted) {
      _showSnack('Permission needed to access files.');
      return;
    }

    final file = await FileHelpers.pickFile(['mp4', 'mov', 'mkv', '3gp', 'avi']);
    if (file == null || file.path == null) return;

    setState(() {
      _busy = true;
      _resultFile = null;
    });

    try {
      final outDir = await FileHelpers.outputDir();
      final outPath =
          '${outDir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.mp3';

      // -vn: drop video stream. -q:a 2: high quality VBR mp3 (lame encoder,
      // included because we're using the GPL ffmpeg_kit_flutter_new build).
      final session = await FFmpegKit.execute(
        '-i "${file.path}" -vn -acodec libmp3lame -q:a 2 "$outPath"',
      );
      final returnCode = await session.getReturnCode();

      if (ReturnCode.isSuccess(returnCode)) {
        setState(() => _resultFile = File(outPath));
      } else {
        _showSnack('Conversion failed. Check the file has an audio track.');
      }
    } catch (e) {
      _showSnack('Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MP4 to MP3')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Pick a video file to extract its audio as MP3.'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _pickAndConvert,
                icon: const Icon(Icons.video_file),
                label: const Text('Pick Video & Convert'),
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
