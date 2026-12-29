import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

Future<void> downloadAndInstallApk(
    String url, void Function(double) onProgress) async {
  final http.Client client = http.Client();
  final http.StreamedResponse resp =
      await client.send(http.Request('GET', Uri.parse(url)));
  final int total = resp.contentLength ?? 0;
  final Directory dir = await getTemporaryDirectory();
  final File file = File('${dir.path}/bwdb-mcq-update.apk');
  final IOSink sink = file.openWrite();
  int received = 0;
  await for (final List<int> chunk in resp.stream) {
    sink.add(chunk);
    received += chunk.length;
    if (total > 0) onProgress(received / total);
  }
  await sink.close();
  client.close();
  await OpenFilex.open(file.path,
      type: 'application/vnd.android.package-archive');
}
