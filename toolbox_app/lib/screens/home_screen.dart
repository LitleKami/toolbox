import 'package:flutter/material.dart';
import 'compress_screen.dart';
import 'mp4_to_mp3_screen.dart';
import 'doc_to_pdf_screen.dart';
import 'speech_to_text_screen.dart';
import 'text_to_speech_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tools = [
      _Tool('Reduce File Size', Icons.compress_rounded,
          'Shrink images and videos', const CompressScreen()),
      _Tool('MP4 to MP3', Icons.audiotrack_rounded,
          'Extract audio from video', const Mp4ToMp3Screen()),
      _Tool('Document to PDF', Icons.picture_as_pdf_rounded,
          'Images or text into a PDF', const DocToPdfScreen()),
      _Tool('Audio to Text', Icons.mic_rounded,
          'Transcribe speech', const SpeechToTextScreen()),
      _Tool('Text to Audio', Icons.record_voice_over_rounded,
          'Read text aloud', const TextToSpeechScreen()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Toolbox'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.95,
          ),
          itemCount: tools.length,
          itemBuilder: (context, i) {
            final tool = tools[i];
            return _ToolCard(tool: tool);
          },
        ),
      ),
    );
  }
}

class _Tool {
  final String title;
  final IconData icon;
  final String subtitle;
  final Widget screen;
  _Tool(this.title, this.icon, this.subtitle, this.screen);
}

class _ToolCard extends StatelessWidget {
  final _Tool tool;
  const _ToolCard({required this.tool});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => tool.screen),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tool.icon, size: 36, color: scheme.primary),
              const SizedBox(height: 12),
              Text(tool.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(tool.subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
