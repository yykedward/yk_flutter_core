import 'dart:io';

import 'package:flutter/foundation.dart';

class YkLogWriter {
  static const logExtension = '.log';
  static const archivedExtension = '.archived';
  static const uploadedExtension = '.uploaded';

  final Future<String> Function() saveDocumentPath;
  final Future<bool> Function(String) uploadCallback;
  final void Function(dynamic)? logCallback;
  final int maxFileSize;
  bool _uploadingFile = false;

  YkLogWriter({
    required this.saveDocumentPath,
    required this.uploadCallback,
    this.logCallback,
    this.maxFileSize = 1024 * 5,
  });

  Future<Directory> _getLogDirectory() async {
    final path = await saveDocumentPath();
    final dir = Directory(path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File?> getLogFile(String fileName) async {
    try {
      final dir = await _getLogDirectory();
      return await File('${dir.path}$fileName$logExtension').create();
    } catch (e) {
      logCallback?.call('创建日志文件失败: $e');
      return null;
    }
  }

  Future<void> writeEntry(File file, String entry) async {
    try {
      await file.writeAsString('$entry\n', mode: FileMode.append);
    } catch (e) {
      logCallback?.call('写入日志失败: $e');
      rethrow;
    }
  }

  Future<bool> rotateFile(File file) async {
    try {
      final newPath = file.path.replaceAll(logExtension, archivedExtension);
      await file.rename(newPath);
      return true;
    } catch (e) {
      logCallback?.call('归档文件失败: $e');
      return false;
    }
  }

  Future<void> archiveAndUpload({
    bool skipActiveFile = false,
    Future<void> Function()? waitForIdle,
  }) async {
    if (_uploadingFile) return;

    // Lock the entire scan before the first await, not individual uploads.
    _uploadingFile = true;
    try {
      await waitForIdle?.call();
      final dir = await _getLogDirectory();
      final files = await dir.list().toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      for (final file in files) {
        try {
          final path = file.path;
          if (path.endsWith(uploadedExtension)) {
            await file.delete();
          } else if (path.endsWith(logExtension)) {
            // The writer owns the active file until its write/rotation finishes.
            if (skipActiveFile) continue;
            final newPath = path.replaceAll(logExtension, archivedExtension);
            final archivedFile = await File(path).rename(newPath);
            await _uploadFile(archivedFile);
          } else if (path.endsWith(archivedExtension)) {
            await _uploadFile(File(path));
          }
        } on FileSystemException catch (e) {
          // Cache files may disappear between listing and accessing them.
          // Continue with the remaining files; failed uploads stay retryable.
          logCallback?.call('处理日志文件失败: $e');
        }
      }
    } catch (e) {
      // A later scan can retry if the cache directory is unavailable.
      logCallback?.call('扫描日志文件失败: $e');
    } finally {
      _uploadingFile = false;
    }
  }

  Future<bool> _uploadFile(File file) async {
    try {
      final content = await file.readAsString();
      logCallback?.call(content);

      final success = await uploadCallback(content);
      if (success) {
        // Do not rely on exists(): the file can disappear before rename().
        final newPath =
            file.path.replaceAll(archivedExtension, uploadedExtension);
        await file.rename(newPath);
      }
      return success;
    } catch (e) {
      // Keep the archive for retry on upload or acknowledgement failure.
      logCallback?.call('上传失败: $e');
      return false;
    }
  }
}

class _LogData {
  final String event;
  final String title;
  final dynamic params;

  _LogData({
    required this.event,
    required this.title,
    required this.params,
  });

  Map<String, dynamic> toJson() => {
        'event': event,
        'title': title,
        'params': params,
      };
}

class YkDigLogUtilDelegate {
  final Future<void> Function() setup;
  final Future<bool> Function(String data) uploadCallBack;
  final Future<String> Function() saveDocumentPath;
  final Future<String> Function(String event, String title, dynamic params)?
      handleData;
  final void Function(dynamic data)? logCallBack;

  const YkDigLogUtilDelegate({
    required this.setup,
    required this.uploadCallBack,
    required this.saveDocumentPath,
    this.handleData,
    this.logCallBack,
  });
}

class YkDigLogUtil {
  static final YkDigLogUtil instance = YkDigLogUtil._();

  YkDigLogUtil._();

  YkDigLogUtilDelegate? _delegate;
  YkLogWriter? _writer;
  String _currentFileName = '';
  bool _isWriting = false;
  final List<String> _logQueue = [];
  Future<void> _pendingLogEntries = Future<void>.value();

  static int maxFileSize = 1024 * 5;

  static Future<void> setup({required YkDigLogUtilDelegate delegate}) async {
    instance._delegate = delegate;
    instance._writer = YkLogWriter(
      saveDocumentPath: () => delegate.saveDocumentPath(),
      uploadCallback: (data) => delegate.uploadCallBack(data),
      logCallback: delegate.logCallBack,
      maxFileSize: maxFileSize,
    );
    return delegate.setup();
  }

  static void addLog({
    required String event,
    required String title,
    required dynamic params,
  }) {
    final entry =
        instance._addLogEntry(event: event, title: title, params: params);
    instance._pendingLogEntries =
        instance._pendingLogEntries.then((_) => entry);
  }

  static Future<void> archiveAndUpload() async {
    await instance._writer?.archiveAndUpload(
      skipActiveFile: instance._isWriting,
      waitForIdle: instance._waitForIdle,
    );
  }

  Future<void> _waitForIdle() async {
    await _pendingLogEntries;
    await _processLogQueue();
    while (_isWriting) {
      await Future<void>.delayed(Duration.zero);
    }
    while (_logQueue.isNotEmpty) {
      await _processLogQueue();
    }
  }

  Future<void> _addLogEntry({
    required String event,
    required String title,
    required dynamic params,
  }) async {
    if (kIsWeb) {
      return;
    }
    final logData =
        await _delegate?.handleData?.call(event, title, params) ?? '';

    _logQueue.add(logData);

    _delegate?.logCallBack?.call(_LogData(
      event: event,
      title: title,
      params: params,
    ).toJson());

    await _processLogQueue();
  }

  Future<void> _processLogQueue() async {
    if (_logQueue.isEmpty || _isWriting) return;

    _isWriting = true;
    final entry = _logQueue.removeAt(0);
    try {
      await _writeLogToFile(entry);
    } finally {
      _isWriting = false;
      if (_logQueue.isNotEmpty) {
        await _processLogQueue();
      }
    }
  }

  Future<void> _writeLogToFile(String logEntry) async {
    if (_currentFileName.isEmpty) {
      _currentFileName = DateTime.now().microsecondsSinceEpoch.toString();
    }

    final writer = _writer;
    if (writer == null) return;

    final file = await writer.getLogFile(_currentFileName);
    if (file == null) {
      _logQueue.insert(0, logEntry);
      return;
    }

    try {
      await writer.writeEntry(file, logEntry);
    } catch (_) {
      _logQueue.insert(0, logEntry);
      return;
    }

    if (await file.length() > maxFileSize) {
      if (await writer.rotateFile(file)) {
        _currentFileName = '';
      }
    }
  }
}
