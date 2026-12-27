import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// 一个线上版本（GitHub latest release）的描述。
class UpdateInfo {
  const UpdateInfo({
    required this.tagName,
    required this.version,
    required this.title,
    required this.notes,
    required this.htmlUrl,
    required this.apkUrl,
    required this.apkName,
    required this.apkSize,
  });

  final String tagName;
  final String version;
  final String title;
  final String notes;
  final String htmlUrl;
  final String apkUrl;
  final String apkName;
  final int apkSize;
}

class UpdateException implements Exception {
  UpdateException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// 下载被用户取消。
class UpdateCancelled implements Exception {}

class UpdateChecker {
  UpdateChecker._();

  static const String repo = 'znsoftm/angrybird';
  static const String _channelName = 'com.maclaw.game.angry_birds/updater';
  static const MethodChannel _channel = MethodChannel(_channelName);
  static const Duration _netTimeout = Duration(seconds: 20);

  /// 当前安装包的 versionName（来自 Android PackageManager）。
  static Future<String> currentVersion() async {
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>(
        'getPackageInfo',
      );
      final name = (info?['versionName'] as String?)?.trim();
      if (name != null && name.isNotEmpty) return name;
    } catch (_) {
      // 通道不可用（例如单元测试）时退回到 pubspec 里写死的版本号。
    }
    return '1.0.1';
  }

  /// 规范化版本号：去掉 v 前缀，去掉预发布/构建后缀。
  static String _normalize(String v) {
    var s = v.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    final plus = s.indexOf('+');
    if (plus >= 0) s = s.substring(0, plus);
    final dash = s.indexOf('-');
    if (dash >= 0) s = s.substring(0, dash);
    return s;
  }

  /// a > b 返回正数，相等返回 0，a < b 返回负数。
  static int compareVersions(String a, String b) {
    List<int> parts(String v) {
      final list = _normalize(v)
          .split('.')
          .map((e) => int.tryParse(e.trim()) ?? 0)
          .toList();
      while (list.length < 3) {
        list.add(0);
      }
      return list;
    }

    final pa = parts(a);
    final pb = parts(b);
    final n = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < n; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x > y ? 1 : -1;
    }
    return 0;
  }

  /// 拉取仓库最新的 GitHub Release。
  static Future<UpdateInfo> fetchLatestRelease() async {
    final uri = Uri.parse('https://api.github.com/repos/$repo/releases/latest');
    http.Response resp;
    try {
      resp = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'angry-birds-android',
            },
          )
          .timeout(_netTimeout);
    } on UpdateException {
      rethrow;
    } catch (_) {
      throw UpdateException('网络连接失败，请检查网络后重试');
    }
    if (resp.statusCode != 200) {
      throw UpdateException('获取版本信息失败（HTTP ${resp.statusCode}）');
    }
    Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw UpdateException('版本信息解析失败');
    }
    final tag = (data['tag_name'] as String?) ?? '';
    if (tag.isEmpty) {
      throw UpdateException('线上没有可用的版本标签');
    }
    final assets = (data['assets'] as List<dynamic>? ?? const []);
    Map<String, dynamic>? picked;
    for (final a in assets) {
      final name = ((a as Map<String, dynamic>)['name'] as String? ?? '')
          .toLowerCase();
      if (!name.endsWith('.apk')) continue;
      if (picked == null) picked = a;
      if (name.contains('release') || name.contains('universal')) {
        picked = a;
        break;
      }
    }
    final apkUrl = (picked?['browser_download_url'] as String?) ?? '';
    if (picked == null || apkUrl.isEmpty) {
      throw UpdateException('最新版本没有提供 APK 安装包');
    }
    var apkName = (picked['name'] as String? ?? 'app-release.apk');
    apkName = apkName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (!apkName.toLowerCase().endsWith('.apk')) apkName = '$apkName.apk';
    return UpdateInfo(
      tagName: tag,
      version: _normalize(tag),
      title: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : tag,
      notes: ((data['body'] as String?) ?? '').trim(),
      htmlUrl:
          (data['html_url'] as String?) ?? 'https://github.com/$repo/releases',
      apkUrl: apkUrl,
      apkName: apkName,
      apkSize: (picked['size'] as num?)?.toInt() ?? 0,
    );
  }

  /// 有更新返回 UpdateInfo，没有则返回 null。
  static Future<UpdateInfo?> checkForUpdate({String? currentVersion}) async {
    final current = currentVersion ?? await UpdateChecker.currentVersion();
    final latest = await fetchLatestRelease();
    return compareVersions(latest.version, current) > 0 ? latest : null;
  }

  static Future<Directory> _downloadDir() async {
    Directory? base;
    try {
      final dirs = await getExternalCacheDirectories();
      if (dirs != null && dirs.isNotEmpty) base = dirs.first;
    } catch (_) {}
    base ??= await getTemporaryDirectory();
    final dir = Directory('${base.path}/update');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 下载 APK 到应用私有缓存目录。已下载完整则直接复用。
  static Future<File> downloadApk(
    UpdateInfo info, {
    void Function(int received, int total)? onProgress,
    bool Function()? shouldCancel,
  }) async {
    final dir = await _downloadDir();
    final file = File('${dir.path}/${info.apkName}');
    try {
      if (await file.exists() &&
          info.apkSize > 0 &&
          await file.length() == info.apkSize) {
        onProgress?.call(info.apkSize, info.apkSize);
        return file;
      }
      if (await file.exists()) await file.delete();

      final client = http.Client();
      IOSink? sink;
      var cancelled = false;
      try {
        final req = http.Request('GET', Uri.parse(info.apkUrl));
        req.headers['User-Agent'] = 'angry-birds-android';
        final resp = await client.send(req).timeout(_netTimeout);
        if (resp.statusCode != 200) {
          throw UpdateException('下载失败（HTTP ${resp.statusCode}）');
        }
        final total = (resp.contentLength != null && resp.contentLength! > 0)
            ? resp.contentLength!
            : info.apkSize;
        sink = file.openWrite();
        var received = 0;
        await for (final chunk in resp.stream.timeout(
          const Duration(seconds: 30),
        )) {
          if (shouldCancel?.call() == true) {
            cancelled = true;
            break;
          }
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total > 0 ? total : received);
        }
        await sink.flush();
        await sink.close();
        sink = null;
        if (cancelled) throw UpdateCancelled();
        if (info.apkSize > 0 && received != info.apkSize) {
          throw UpdateException('安装包下载不完整，请重试');
        }
        if (received < 1024 * 100) {
          throw UpdateException('安装包下载异常，请重试');
        }
        return file;
      } finally {
        try {
          await sink?.close();
        } catch (_) {}
        client.close();
        if (cancelled) {
          try {
            if (await file.exists()) await file.delete();
          } catch (_) {}
        }
      }
    } on UpdateException {
      rethrow;
    } on UpdateCancelled {
      rethrow;
    } catch (_) {
      throw UpdateException('下载中断，请检查网络后重试');
    }
  }

  /// 调起系统安装界面。返回 'started' 或 'permission_required'。
  static Future<String> installApk(File apk) async {
    try {
      final res = await _channel.invokeMethod<String>('installApk', {
        'path': apk.path,
      });
      return res ?? 'failed';
    } on PlatformException catch (e) {
      throw UpdateException(e.message ?? '无法调起安装程序');
    } on MissingPluginException {
      throw UpdateException('当前环境不支持安装 APK');
    }
  }
}
