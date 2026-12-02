import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/skilled_ai_document.dart';

abstract class SkilledAiFiles {
  Future<String> saveDocx(Uint8List bytes, String filename);
  Future<void> shareDocx(String path, String filename);
}

class DeviceSkilledAiFiles implements SkilledAiFiles {
  static const _filesChannel = MethodChannel('com.bmhm.bmhm_teacher/files');

  @override
  Future<String> saveDocx(Uint8List bytes, String filename) async {
    final safeName = skilledAiDownloadName(filename);
    final root = await getApplicationDocumentsDirectory();
    final folder = Directory('${root.path}/skilled_ai');
    await folder.create(recursive: true);
    final file = File('${folder.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);
    if (Platform.isAndroid) {
      try {
        await _filesChannel.invokeMethod<String>('saveToDownloads', {
          'fileName': safeName,
          'bytes': bytes,
          'mimeType': skilledAiDocxMime,
        });
      } catch (_) {
        // The copy in app documents is still available to open or share.
      }
    }
    return file.path;
  }

  @override
  Future<void> shareDocx(String path, String filename) {
    return SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(path, mimeType: skilledAiDocxMime, name: filename),
        ],
        title: filename,
      ),
    );
  }
}
