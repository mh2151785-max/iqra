// Where a harness writes the frames it captures.
//
// Every capture goes into a directory of its own for the run that made it,
// keyed by the process id and the moment the run started. That is not tidiness:
// a full suite run at concurrency 6 once overwrote three reader frames while a
// report was being written from them, and the report described bytes that no
// longer existed on disk. A capture another process can overwrite is not
// evidence, so no two runs can now write the same path.
import 'dart:io';

String? _dir;

/// The directory for this run, created on first use.
String runDir() {
  final String? cached = _dir;
  if (cached != null) return cached;
  final Directory d = Directory(
      '/downloads/runs/${pid}-${DateTime.now().millisecondsSinceEpoch}');
  d.createSync(recursive: true);
  _dir = d.path;
  return d.path;
}

/// A path inside this run's directory.
String runFile(String name) => '${runDir()}/$name';
