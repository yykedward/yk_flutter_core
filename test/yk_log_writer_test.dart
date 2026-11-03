import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yk_flutter_core/src/services/yk_dig_log_util.dart';
import 'package:yk_flutter_core/src/services/yk_log_writer.dart';

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('yk_log_writer_test_');
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  YkLogWriter createWriter(Future<bool> Function(String) uploadCallback) {
    return YkLogWriter(
      saveDocumentPath: () async => '${directory.path}/',
      uploadCallback: uploadCallback,
    );
  }

  test('concurrent scans upload each archive exactly once', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final uploaded = <String>[];
    final writer = createWriter((content) async {
      uploaded.add(content);
      if (!started.isCompleted) started.complete();
      await release.future;
      return true;
    });
    File('${directory.path}/one.archived').writeAsStringSync('one');
    File('${directory.path}/two.archived').writeAsStringSync('two');

    final first = writer.archiveAndUpload();
    final second = writer.archiveAndUpload();
    await started.future;
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(uploaded, hasLength(1));
    expect(['one', 'two'], contains(uploaded.single));
    release.complete();
    await Future.wait([first, second]);
    expect(uploaded, unorderedEquals(['one', 'two']));
    expect(File('${directory.path}/one.uploaded').existsSync(), isTrue);
    expect(File('${directory.path}/two.uploaded').existsSync(), isTrue);
  });

  test('upload exception retains archive and allows a later retry', () async {
    final archive = File('${directory.path}/retry.archived')
      ..writeAsStringSync('retry');
    final writer = createWriter((_) async => throw StateError('network'));

    await writer.archiveAndUpload();

    expect(archive.existsSync(), isTrue);
    final retryingWriter = createWriter((_) async => true);
    await retryingWriter.archiveAndUpload();
    expect(File('${directory.path}/retry.uploaded').existsSync(), isTrue);
  });

  test('missing archive does not escape or stop the remaining scan', () async {
    final missing = File('${directory.path}/a-missing.archived')
      ..writeAsStringSync('missing');
    final retry = File('${directory.path}/z-retry.archived')
      ..writeAsStringSync('retry');
    final messages = <dynamic>[];
    final writer = YkLogWriter(
      saveDocumentPath: () async => '${directory.path}/',
      logCallback: messages.add,
      uploadCallback: (content) async {
        expect(['missing', 'retry'], contains(content));
        if (content == 'missing') missing.deleteSync();
        return true;
      },
    );

    await writer.archiveAndUpload();

    expect(retry.existsSync(), isFalse);
    expect(File('${directory.path}/z-retry.uploaded').existsSync(), isTrue);
  });

  test('unavailable directory releases scan lock for a later retry', () async {
    var directoryAvailable = false;
    var uploads = 0;
    final writer = YkLogWriter(
      saveDocumentPath: () async {
        if (!directoryAvailable) throw const FileSystemException('unavailable');
        return '${directory.path}/';
      },
      uploadCallback: (_) async {
        uploads++;
        return true;
      },
    );

    await writer.archiveAndUpload();
    File('${directory.path}/retry.archived').writeAsStringSync('retry');
    directoryAvailable = true;
    await writer.archiveAndUpload();

    expect(uploads, 1);
    expect(File('${directory.path}/retry.uploaded').existsSync(), isTrue);
  });

  test('active log remains pending while its writer is working', () async {
    final active = File('${directory.path}/active.log')
      ..writeAsStringSync('pending');
    final writer = createWriter((_) async => true);

    await writer.archiveAndUpload(skipActiveFile: true);

    expect(active.existsSync(), isTrue);
    expect(File('${directory.path}/active.archived').existsSync(), isFalse);

    await writer.archiveAndUpload(skipActiveFile: false);

    expect(File('${directory.path}/active.uploaded').existsSync(), isTrue);
  });

  test('rapid rotation retains every archive and waits for its upload',
      () async {
    YkDigLogUtil.maxFileSize = 1;
    var uploads = 0;
    await YkDigLogUtil.setup(
      delegate: YkDigLogUtilDelegate(
        setup: () async {},
        saveDocumentPath: () async => '${directory.path}/',
        uploadCallBack: (_) async {
          uploads++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return false;
        },
        handleData: (_, title, __) async => title,
      ),
    );

    for (var i = 0; i < 5; i++) {
      YkDigLogUtil.addLog(event: 'event', title: '$i', params: null);
    }
    await YkDigLogUtil.archiveAndUpload();

    final archives = directory
        .listSync()
        .where((file) => file.path.endsWith('.archived'))
        .toList();
    final events = archives
        .map((file) => File(file.path).readAsStringSync().trim())
        .toSet();
    expect(archives, hasLength(5));
    expect(events, {'0', '1', '2', '3', '4'});
    expect(uploads, 5);
  });
}
