import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../widgets/file_helpers.dart';
import '../widgets/result_card.dart';

class TextToSpeechScreen extends StatefulWidget {
  const TextToSpeechScreen({super.key});
  @override
  State<TextToSpeechScreen> createState() => _TextToSpeechScreenState();
}

class _TextToSpeechScreenState extends State<TextToSpeechScreen> {
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _controller = TextEditingController();
  bool _speaking = false;
  bool _synthesizing = false;
  File? _resultFile;

  @override
  void initState() {
    super.initState();
    _tts.setStartHandler(() => setState(() => _speaking = true));
    _tts.setCompletionHandler(() => setState(() => _speaking = false));
    _tts.setCancelHandler(() => setState(() => _speaking = false));
    _tts.setErrorHandler((msg) {
      setState(() => _speaking = false);
      _showSnack('TTS error: $msg');
    });
  }

  Future<void> _speak() async {
    if (_controller.text.trim().isEmpty) return;
    await _tts.speak(_controller.text.trim());
  }

  Future<void> _stop() async {
    await _tts.stop();
    setState(() => _speaking = false);
  }

  Future<void> _saveAsAudio() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() {
      _synthesizing = true;
      _resultFile = null;
    });
    try {
      final outDir = await FileHelpers.outputDir();
      final outPath =
          '${outDir.path}/speech_${DateTime.now().millisecondsSinceEpoch}.wav';

      // synthesizeToFile writes directly to device storage — supported
      // on Android via the platform TTS engine.
      final result = await _tts.synthesizeToFile(
        _controller.text.trim(),
        outPath,
        true, // isFullPath — outPath is already an absolute path
      );

      if (result == 1) {
        setState(() => _resultFile = File(outPath));
      } else {
        _showSnack('Could not save audio file.');
      }
    } catch (e) {
      _showSnack('Failed: $e');
    } finally {
      if (mounted) setState(() => _synthesizing = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Text to Audio')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Type or paste text. Uses your device\'s built-in text-to-speech engine.',
              ),
              const SizedBox(height: 16),
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    hintText: 'Enter text to read aloud...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _speaking ? _stop : _speak,
                      icon: Icon(_speaking ? Icons.stop : Icons.play_arrow),
                      label: Text(_speaking ? 'Stop' : 'Play'),
                      style: _speaking
                          ? FilledButton.styleFrom(
                              backgroundColor: Colors.red)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _synthesizing ? null : _saveAsAudio,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Save as Audio'),
                    ),
                  ),
                ],
              ),
              if (_synthesizing) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_resultFile != null) ResultCard(file: _resultFile!),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tts.stop();
    _controller.dispose();
    super.dispose();
  }
}
