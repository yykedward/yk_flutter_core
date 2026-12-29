/*
* @author edward
* create at 2026/12/29
*/

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:yk_flutter_core/src/logging/yk_log.dart';
import 'package:http/http.dart';

class YkFileCacheManager {
  static YkFileCacheManager? _instance;

  String _directPath = "";

  factory YkFileCacheManager.getInstance() {
    _instance ??= YkFileCacheManager._();
    return _instance!;
  }

  YkFileCacheManager._();

  // 获取保存路径
  Future<String> _getCachePath(String url) async {
    final cacheDirPath = await getCacheDirPath();
    final directPath = "$cacheDirPath/file_cache";

    Directory directory = Directory(directPath);
    await directory.create(recursive: true);

    _directPath = directPath;
    final fileName = url.split("/").last;
    return "$_directPath/$fileName";
  }

  // 获取文件数据，如果没有就去下载
  /// 命中缓存直接返回；未命中则下载并写入缓存。
  /// 下载失败或响应状态非 200 时记录 [YkLog.error] 并返回 null。
  Future<Uint8List?> getFileData(String url) async {
    if (kIsWeb) {
      return null;
    }
    try {
      final cacheData = await _getCacheData(url);
      if (cacheData != null) {
        await YkLog.log(msg: "缓存过了$url");
        return cacheData;
      }

      final response = await get(Uri.parse(url));
      if (response.statusCode != 200) {
        await YkLog.error(
            msg: "下载文件失败: $url, statusCode: ${response.statusCode}");
        return null;
      }
      final file = File(await _getCachePath(url));
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return response.bodyBytes;
    } catch (e) {
      await YkLog.error(msg: "获取缓存文件异常: $url, error: $e");
      return null;
    }
  }

  Future<Uint8List?> _getCacheData(String url) async {
    final file = File(await _getCachePath(url));
    if (file.existsSync()) {
      await YkLog.log(msg: "有这个文件");
      return file.readAsBytes();
    } else {
      await YkLog.log(msg: "没有这个文件");
      return null;
    }
  }

  /// 返回 [url] 对应的本地缓存路径（不保证文件已存在）。
  Future<String> cachePath(String url) async {
    return await _getCachePath(url);
  }

  /// 返回临时目录路径，获取失败时返回空字符串。
  Future<String> getCacheDirPath() async {
    if (kIsWeb) {
      return "";
    }
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDirPath = tempDir.path;
      return cacheDirPath;
    } catch (e) {
      await YkLog.error(msg: "获取缓存目录失败: $e");
      return "";
    }
  }
}
