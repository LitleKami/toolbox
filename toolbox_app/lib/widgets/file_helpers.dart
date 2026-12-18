import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Centralized helpers so every screen handles permissions/output paths
/// the same way. Keeping this in one place avoids the classic bug where
/// each screen requests permissions slightly differently and one of them
/// breaks on a specific Android version.
class FileHelpers {
  /// Request the permissions actually needed for picking/saving media.
  /// On Android 13+ these are the granular READ_MEDIA_* permissions;
  /// on older Android, permission_handler maps automatically to legacy
  /// storage permission. Returns true if we can proceed.
  static Future<bool> requestMediaPermissions() async {
    final statuses = await [
      Permission.audio,
      Permission.videos,
      Permission.photos,
    ].request();
    // On Android <13 these map to storage; on iOS to photo library.
    // We only need at least one to succeed for file_picker to work,
    // since file_picker uses SAF (Storage Access Framework) internally
    // on modern Android and doesn't strictly require these — but
    // requesting them up front avoids silent failures on some OEM skins.
    return statuses.values.any((s) => s.isGranted) || Platform.isIOS;
  }

  static Future<bool> requestMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// Opens the system file picker restricted to the given extensions.
  static Future<PlatformFile?> pickFile(List<String> extensions) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      withData: false, // keep it a path reference, not loaded into memory
    );
    if (result == null || result.files.isEmpty) return null;
    return result.files.first;
  }

  /// Returns a writable output directory. Uses the app's own external
  /// files directory — this does NOT require any storage permission on
  /// any Android version, and files here are visible to the user via
  /// the Files app under Android/data, and are removed on uninstall.
  /// We surface a "Share" button on results so users can move files
  /// wherever they actually want (Downloads, Drive, etc).
  static Future<Directory> outputDir() async {
    final dir = await getExternalStorageDirectory();
    final outDir = Directory('${dir!.path}/Toolbox_Output');
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }
    return outDir;
  }

  static String humanFileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB'];
    var i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(size < 10 && i > 0 ? 1 : 0)} ${suffixes[i]}';
  }
}
