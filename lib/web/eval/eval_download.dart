// 8.3 Saves the evaluation file through the browser's own download (spec 039). Nothing is sent
// anywhere: the student keeps the file and decides whom to give it to.
import 'eval_download_stub.dart' if (dart.library.js_interop) 'eval_download_web.dart' as impl;

/// Returns false where a download is not possible (tests, the phone).
bool downloadTextFile(String fileName, String text) => impl.downloadTextFile(fileName, text);
