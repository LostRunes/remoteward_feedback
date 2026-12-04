import 'dart:io';

import 'package:media_store_plus/media_store_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../logging/log.dart';

/// Where a file ended up after [StorageService] saved it.
class SavedFile {
  const SavedFile({required this.uri, required this.displayPath});

  /// content:// URI on Android, file path on iOS.
  final String uri;

  /// Human-readable location shown to the owner and written to the CSV.
  final String displayPath;
}

class StorageException implements Exception {
  const StorageException(this.message);
  final String message;

  @override
  String toString() => 'StorageException: $message';
}

/// Saves files into shared Downloads/RemoteWardFeedback through MediaStore
/// (Android 10+ needs no storage permission for this). On iOS, which has no
/// shared Downloads folder, files go to the app's Documents folder.
class StorageService {
  static const appFolder = 'RemoteWardFeedback';
  static const mediaFolder = '$appFolder/media';

  bool _initialised = false;

  Future<void> _ensureInitialised() async {
    if (_initialised || !Platform.isAndroid) return;
    await MediaStore.ensureInitialized();
    MediaStore.appFolder = appFolder;
    _initialised = true;
  }

  /// Copies [sourcePath] into Downloads/[relativeFolder]/[fileName].
  /// The source file is left untouched.
  Future<SavedFile> saveCopy({
    required String sourcePath,
    required String fileName,
    String relativeFolder = appFolder,
  }) async {
    await _ensureInitialised();

    // MediaStore deletes the file it is given, so hand it a temp copy named
    // exactly as the final file.
    final tempDir = await getTemporaryDirectory();
    final staging = Directory(p.join(tempDir.path, 'staging'));
    await staging.create(recursive: true);
    final temp = await File(sourcePath).copy(p.join(staging.path, fileName));

    if (Platform.isAndroid) {
      final info = await MediaStore().saveFile(
        tempFilePath: temp.path,
        dirType: DirType.download,
        dirName: DirName.download,
        relativePath: relativeFolder,
      );
      if (await temp.exists()) await temp.delete();
      if (info == null || info.isDuplicated) {
        throw StorageException('Could not save $fileName to Downloads.');
      }
      log.i('Saved ${info.name} to Download/$relativeFolder');
      return SavedFile(
        uri: info.uri.toString(),
        displayPath: 'Download/$relativeFolder/${info.name}',
      );
    }

    final docs = await getApplicationDocumentsDirectory();
    final target = Directory(p.join(docs.path, relativeFolder));
    await target.create(recursive: true);
    final saved = await temp.rename(p.join(target.path, fileName));
    return SavedFile(
      uri: saved.path,
      displayPath: 'Documents/$relativeFolder/$fileName',
    );
  }

  /// A file path the app can read for a saved file, or null if it is gone
  /// (deleted, or created by an earlier install of the app).
  Future<String?> readablePath({
    required String uri,
    required String displayPath,
  }) async {
    if (!Platform.isAndroid) {
      return await File(uri).exists() ? uri : null;
    }
    await _ensureInitialised();
    try {
      final path = await MediaStore().getFilePathFromUri(uriString: uri);
      if (path != null && await File(path).exists()) return path;
    } catch (e) {
      log.w('Could not resolve $uri: $e');
    }
    final guess = '/storage/emulated/0/$displayPath';
    return await File(guess).exists() ? guess : null;
  }

  /// Writes [contents] to Downloads/RemoteWardFeedback/[fileName] and keeps a
  /// private copy for sharing. Returns the saved file and the private path.
  Future<(SavedFile, String)> saveText({
    required String fileName,
    required String contents,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final exports = Directory(p.join(docs.path, 'exports'));
    await exports.create(recursive: true);
    final local = File(p.join(exports.path, fileName));
    await local.writeAsString(contents, flush: true);
    final saved = await saveCopy(sourcePath: local.path, fileName: fileName);
    return (saved, local.path);
  }
}
