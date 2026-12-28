// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html';

Future<String?> pickPdf() async {
  final input = FileUploadInputElement()..accept = 'application/pdf';
  input.click();
  await input.onChange.first;
  final f = input.files?.first;
  if (f == null) return null;
  if (f.size > 1200000) throw FormatException();
  final r = FileReader()..readAsDataUrl(f);
  await r.onLoadEnd.first;
  return (r.result as String).split(',').last;
}

Future<void> openSource(String url) async {
  window.open(url, '_blank', 'noopener,noreferrer');
}
