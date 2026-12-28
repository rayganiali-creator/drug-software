import 'dart:convert';

import 'package:flutter/services.dart';

Future<String?> pickPdf() async {
  final b = await const MethodChannel('medsmarter/profile_photos')
      .invokeMethod<Uint8List>('pick', {'pdf': true});
  if (b == null) return null;
  if (b.length > 1200000) throw FormatException();
  return base64Encode(b);
}

Future<void> openSource(String url) =>
    const MethodChannel('medsmarter/source').invokeMethod('open', url);
