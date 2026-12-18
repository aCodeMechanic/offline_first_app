import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/visit.dart';
import 'package:offline_first_app/visit_photos.dart';

import 'memory_repo.dart';

void main() {
  test('photo write failure blocks save and rejected insert removes only its own copy', () async {
    final dir = await Directory.systemTemp.createTemp('field-photos');
    addTearDown(() => dir.delete(recursive: true));
    final source = File('${dir.path}/pick.jpg');
    final repo = MemoryRepo();
    final visit = Visit(
      id: 'a',
      shopName: 'Grove',
      outcome: outcomes.first,
      note: '',
      createdAt: DateTime.now(),
      photoPath: source.path,
    );
    await expectLater(
      saveWithPhoto(repo, visit, documents: dir),
      throwsA(isA<FileSystemException>()),
    );
    expect(repo.rows, isEmpty);
    await source.writeAsBytes([1, 2, 3]);
    await saveWithPhoto(repo, visit, documents: dir);
    await expectLater(
      saveWithPhoto(repo, visit, documents: dir),
      throwsStateError,
    );
    expect(await Directory('${dir.path}/photos').list().length, 1);
    expect(await File(repo.rows['a']!.photoPath!).readAsBytes(), [1, 2, 3]);
    expect(await source.exists(), isTrue);
  });
}
