import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'update_service.dart';

/// 检查更新。manual=false 时静默检查，只在有新版本时弹窗。
Future<void> checkForUpdates(
  BuildContext context, {
  bool manual = false,
}) async {
  if (manual) {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _UpdateDialog(manual: true),
    );
    return;
  }
  try {
    final info = await UpdateChecker.checkForUpdate();
    if (info == null) return;
    if (!context.mounted) return;
    final current = await UpdateChecker.currentVersion();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _UpdateDialog(
        manual: false,
        initialInfo: info,
        currentVersion: current,
      ),
    );
  } catch (_) {
    // 自动检查失败时不打扰玩家。
  }
}

enum _Phase {
  checking,
  latest,
  available,
  downloading,
  ready,
  installing,
  installed,
  error,
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({
    required this.manual,
    this.initialInfo,
    this.currentVersion,
  });

  final bool manual;
  final UpdateInfo? initialInfo;
  final String? currentVersion;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  _Phase _phase = _Phase.checking;
  UpdateInfo? _info;
  String _current = '';
  String? _error;
  int _received = 0;
  int _total = 0;
  File? _apk;
  bool _cancelRequested = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    if (widget.manual) {
      _check();
    } else {
      _info = widget.initialInfo;
      _current = widget.currentVersion ?? '';
      _phase = _Phase.available;
    }
  }

  Future<void> _check() async {
    setState(() {
      _phase = _Phase.checking;
      _error = null;
      _notice = null;
    });
    try {
      final current = await UpdateChecker.currentVersion();
      final latest = await UpdateChecker.fetchLatestRelease();
      if (!mounted) return;
      setState(() {
        _current = current;
        _info = latest;
        _phase = UpdateChecker.compareVersions(latest.version, current) > 0
            ? _Phase.available
            : _Phase.latest;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is UpdateException ? e.message : '检查更新失败，请稍后重试';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _startDownload() async {
    final info = _info;
    if (info == null) return;
    setState(() {
      _phase = _Phase.downloading;
      _received = 0;
      _total = info.apkSize;
      _error = null;
      _cancelRequested = false;
    });
    try {
      final file = await UpdateChecker.downloadApk(
        info,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
          });
        },
        shouldCancel: () => _cancelRequested,
      );
      if (!mounted) return;
      setState(() {
        _apk = file;
        _phase = _Phase.ready;
      });
    } on UpdateCancelled {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.available;
        _notice = '已取消下载';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is UpdateException ? e.message : '下载失败，请稍后重试';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _install() async {
    final apk = _apk;
    if (apk == null) return;
    setState(() {
      _phase = _Phase.installing;
      _error = null;
      _notice = null;
    });
    try {
      final res = await UpdateChecker.installApk(apk);
      if (!mounted) return;
      if (res == 'started') {
        setState(() {
          _phase = _Phase.installed;
          _notice = '已调起系统安装界面，按提示完成安装即可。';
        });
      } else {
        setState(() {
          _phase = _Phase.ready;
          _notice = '请先允许「愤怒的小鸟」安装应用，然后回来再点一次「立即安装」。';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.ready;
        _notice = e is UpdateException ? e.message : '无法调起安装程序';
      });
    }
  }

  String _fmtSize(int bytes) {
    if (bytes <= 0) return '0 MB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  Widget _body() {
    final info = _info;
    switch (_phase) {
      case _Phase.checking:
        return const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            SizedBox(width: 14),
            Text('正在检查更新…'),
          ],
        );
      case _Phase.latest:
        return Text('当前已是最新版本 v$_current。');
      case _Phase.error:
        return Text(_error ?? '出错了，请稍后重试');
      case _Phase.available:
      case _Phase.downloading:
      case _Phase.ready:
      case _Phase.installing:
      case _Phase.installed:
        if (info == null) return const Text('没有可用的版本信息');
        final children = <Widget>[
          Text(
            '当前版本 v$_current  →  最新版本 v${info.version}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (info.apkSize > 0)
            Text(
              '安装包大小：${_fmtSize(info.apkSize)}',
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          const SizedBox(height: 8),
          if (info.notes.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    info.notes,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ),
              ),
            ),
          if (_phase == _Phase.downloading) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: _total > 0 ? (_received / _total).clamp(0.0, 1.0) : null,
            ),
            const SizedBox(height: 6),
            Text(
              _total > 0
                  ? '正在下载 ${_fmtSize(_received)} / ${_fmtSize(_total)}'
                  : '正在下载 ${_fmtSize(_received)}',
              style: const TextStyle(fontSize: 13),
            ),
          ],
          if (_notice != null) ...[
            const SizedBox(height: 12),
            Text(
              _notice!,
              style: const TextStyle(fontSize: 13, color: Colors.deepOrange),
            ),
          ],
        ];
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        );
    }
  }

  String _title() {
    if (_phase == _Phase.available ||
        _phase == _Phase.downloading ||
        _phase == _Phase.ready ||
        _phase == _Phase.installing ||
        _phase == _Phase.installed) {
      return '发现新版本 v${_info?.version ?? ''}';
    }
    return widget.manual ? '检查更新' : '游戏更新';
  }

  List<Widget> _actions() {
    switch (_phase) {
      case _Phase.checking:
        return const [];
      case _Phase.latest:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ];
      case _Phase.error:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
          FilledButton(onPressed: _check, child: const Text('重试')),
        ];
      case _Phase.available:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('稍后'),
          ),
          FilledButton(onPressed: _startDownload, child: const Text('立即更新')),
        ];
      case _Phase.downloading:
        return [
          TextButton(
            onPressed: () {
              setState(() => _cancelRequested = true);
            },
            child: const Text('取消下载'),
          ),
        ];
      case _Phase.ready:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('稍后'),
          ),
          FilledButton(onPressed: _install, child: const Text('立即安装')),
        ];
      case _Phase.installing:
        return const [];
      case _Phase.installed:
        return [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('完成'),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: _phase == _Phase.latest
          ? const Icon(Icons.check_circle, color: Colors.green, size: 40)
          : const Icon(Icons.system_update, color: Colors.deepOrange, size: 40),
      title: Text(_title(), textAlign: TextAlign.center),
      content: SizedBox(width: 320, child: _body()),
      actionsAlignment: MainAxisAlignment.center,
      actions: _actions(),
    );
  }
}
