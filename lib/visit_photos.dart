import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'visit_repository.dart';
import 'visit.dart';

Future<String?> recoverPhoto() async {
  if (!Platform.isAndroid) return null;
  try {
    final lost = await ImagePicker().retrieveLostData();
    return lost.files?.firstOrNull?.path;
  } catch (error) {
    debugPrint('Photo recovery unavailable: ${error.runtimeType}');
    return null;
  }
}

/// Copy only on save. A unique destination keeps a failed insert from
/// deleting an earlier visit's photo or the picker's original.
Future<void> saveWithPhoto(
  VisitRepository repo,
  Visit visit, {
  Directory? documents,
}) async {
  final source = visit.photoPath;
  if (source == null) return repo.insert(visit);
  final dir = Directory(
    p.join(
      (documents ?? await getApplicationDocumentsDirectory()).path,
      'photos',
    ),
  );
  await dir.create(recursive: true);
  final target = File(
    p.join(dir.path, '${newVisitId()}${p.extension(source)}'),
  );
  try {
    await File(source).copy(target.path);
    await repo.insert(visit.copyWith(photoPath: target.path));
  } catch (_) {
    try {
      if (await target.exists()) await target.delete();
    } on FileSystemException {
      debugPrint('Could not remove an uncommitted photo.');
    }
    rethrow;
  }
}
