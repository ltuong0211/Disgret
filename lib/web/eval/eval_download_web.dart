import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool downloadTextFile(String fileName, String text) {
  final bytes = utf8.encode(text);
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: 'application/json'));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body?.append(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
  return true;
}
