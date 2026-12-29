import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'update_download_stub.dart'
    if (dart.library.io) 'update_download_io.dart';

/// Build number injected automatically by CI (GitHub run number) —
/// every build is higher than the last, no manual bump ever.
const int kBuildNumber = int.fromEnvironment('BUILD_NUMBER', defaultValue: 4);
const String _runsUrl =
    'https://api.github.com/repos/rofiqmpi/BWDB-MCQ/actions/runs'
    '?branch=main&status=success&per_page=1';
const String _apkUrl =
    'https://github.com/rofiqmpi/BWDB-MCQ/releases/download/v1.0.0/bwdb-mcq.apk';

/// Full-bleed bottom update bar: flush with left, right and bottom edges,
/// an overlay layer ON TOP of the home content (content does not move).
/// The whole bar is the button. Tapping downloads the APK inside the app
/// (progress shown on the bar) and opens the system install prompt
/// directly — no website, no GitHub page.
class UpdateNotice extends StatefulWidget {
  const UpdateNotice({super.key, required this.scale});
  final double scale;
  @override
  State<UpdateNotice> createState() => _UpdateNoticeState();
}

class _UpdateNoticeState extends State<UpdateNotice> {
  String? _url;
  double? _progress;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    // Primary: version.json on GitHub Pages (no API rate limit).
    try {
      final http.Response v = await http
          .get(Uri.parse(
              'https://rofiqmpi.github.io/BWDB-MCQ/version.json'
              '?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 8));
      if (v.statusCode == 200) {
        final Map<String, dynamic> j =
            jsonDecode(v.body) as Map<String, dynamic>;
        final int build = (j['build'] as num?)?.toInt() ?? 0;
        if (build > kBuildNumber && mounted) {
          setState(() => _url = _apkUrl);
          return;
        }
        if (build > 0) return;
      }
    } catch (_) {}
    try {
      final http.Response r = await http
          .get(Uri.parse(_runsUrl))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      final Map<String, dynamic> j =
          jsonDecode(r.body) as Map<String, dynamic>;
      final List<dynamic> runs = j['workflow_runs'] as List<dynamic>? ?? [];
      final int build = runs.isEmpty
          ? 0
          : ((runs.first as Map<String, dynamic>)['run_number'] as num?)
                  ?.toInt() ??
              0;
      if (build > kBuildNumber && mounted) {
        setState(() => _url = _apkUrl);
      }
    } catch (_) {
      // Offline or fetch failed: no bar, app works as before.
    }
  }

  Future<void> _downloadAndInstall() async {
    if (_url == null || _progress != null) return;
    setState(() {
      _progress = 0;
      _failed = false;
    });
    try {
      await downloadAndInstallApk(_url!, (double p) {
        if (mounted) setState(() => _progress = p);
      });
      if (mounted) setState(() => _progress = null);
    } catch (_) {
      if (mounted) {
        setState(() {
          _progress = null;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_url == null || kIsWeb) return const SizedBox.shrink();
    final String label = _progress != null
        ? 'Downloading… ${(_progress! * 100).round()}%'
        : (_failed ? 'আবার চেষ্টা করো — Update Now' : 'Update Now');
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _downloadAndInstall,
          child: Container(
            padding: EdgeInsets.fromLTRB(
                24, 18, 24, 18 + MediaQuery.paddingOf(context).bottom),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: <Color>[
                Color(0xFF1B1464),
                Color(0xFF3B2FBF),
              ]),
              boxShadow: <BoxShadow>[
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 12,
                    offset: Offset(0, -4)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.system_update,
                    color: Colors.white, size: 24),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
