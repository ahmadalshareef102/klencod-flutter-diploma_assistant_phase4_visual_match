import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// يفتح معاينة الطباعة (ومنها الطباعة أو الحفظ كملف PDF).
Future<void> printPdfBytes(Uint8List bytes, String name) async {
  await Printing.layoutPdf(
    name: name,
    onLayout: (_) async => bytes,
  );
}

/// يحفظ الملف مؤقتاً ثم يفتح نافذة المشاركة (واتساب، حفظ، إلخ).
Future<void> shareBytes(
  Uint8List bytes,
  String fileName,
  String mime, {
  String? text,
}) async {
  final dir = await getTemporaryDirectory();
  final f = File(p.join(dir.path, fileName));
  await f.writeAsBytes(bytes, flush: true);
  await Share.shareXFiles(
    <XFile>[XFile(f.path, mimeType: mime)],
    text: text,
  );
}
