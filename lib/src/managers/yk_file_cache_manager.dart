
/*
* @author edward
* create at 2026/12/29
*/

import 'dart:io';
import 'dart:typed_data';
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

  // 获取 Svga文件，如果没有就去下载
  Future<Uint8List> getFileData(String url) async {
    final cacheData = await _getCacheData(url);
    if (cacheData != null) {
      YkLog.log(msg: "缓存过了$url");
      return cacheData;
    }

    final response = await get(Uri.parse(url));
    final file = File((await _getCachePath(url)));
    file.writeAsBytes(response.bodyBytes);
    return response.bodyBytes;
  }

  Future<Uint8List?> _getCacheData(String url) async {
    final file = File((await _getCachePath(url)));
    if (file.existsSync()) {
      YkLog.log(msg: "有这个文件");
      return file.readAsBytes();
    } else {
      YkLog.log(msg: "没有这个文件");
      return null;
    }
  }

  Future<String> cachePath(String url) async {
    return await _getCachePath(url);
  }
  Future<String> getCacheDirPath() async {
    final tempDir = await getTemporaryDirectory();
    final cacheDirPath = tempDir.path;
    return cacheDirPath;
  }
}