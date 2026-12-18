import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../widgets/file_helpers.dart';

class SpeechToTextScreen extends StatefulWidget {
  const SpeechToTextScreen({super.key});
  @override
  State<SpeechToTextScreen> createState() => _SpeechToTextScreenState();
}

class _SpeechToTextScreenState extends State<SpeechToTextScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _available = false;
  bool _listening = false;
  String _text = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final granted = await FileHelpers.requestMicPermission();
    if (!granted) {
      _showSnack('Microphone permission is required for transcription.');
      return;
    }
    final available = await _speech.initialize(
      onError: (e) => _showSnack('Speech error: ${e.errorMsg}'),
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _listening = false);
        }
      },
    );
    setState(() => _available = available);
    if (!available) {
      _showSnack('Speech recognition isn\'t available on this device.');
    }
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        setState(() => _text = result.recognizedWords);
      },
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  void _copyText() {
    Clipboard.setData(ClipboardData(text: _text));
    _showSnack('Copied to clipboard.');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Audio to Text')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tap the mic and speak. Uses your device\'s built-in '
                'speech recognizer — works offline if you\'ve downloaded '
                'an offline language pack in Android Settings.',
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  width: double.infinity,
                  child: SingleChildScrollView(
                    child: Text(
                      _text.isEmpty ? 'Transcript will appear here...' : _text,
                      style: TextStyle(
                        color: _text.isEmpty
                            ? Theme.of(context).colorScheme.outline
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _available ? _toggleListening : null,
                      icon: Icon(_listening ? Icons.stop : Icons.mic),
                      label: Text(_listening ? 'Stop' : 'Start Listening'),
                      style: _listening
                          ? FilledButton.styleFrom(
                              backgroundColor: Colors.red)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: _text.isEmpty ? null : _copyText,
                    icon: const Icon(Icons.copy),
                    tooltip: 'Copy',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }
}
