import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Eingang für Stücke aus Scrivi (Noten schreiben, gleiche Familie): Scrivi legt jedes gesendete
/// Stück in `<Dokumente>/Volti-Eingang/<Kennung>/` ab, als PDF und zuletzt `scrivi.json`
/// (Format `scrivi-volti` v1). Volti übernimmt es in die Bibliothek und löscht das Paket danach.
/// Ordner- und Dateinamen nie übersetzen.
class ScriviPackage {
  ScriviPackage({
    required this.dir,
    required this.id,
    required this.title,
    required this.pdfPath,
    required this.source,
    this.artist = '',
    this.key = '',
    this.tempo,
    this.beats,
    this.audioPath,
    this.audioHash,
    this.marks,
  });

  /// Tonspur im Paket (null = keine) und das Kennzeichen ihres Klangs.
  final String? audioPath;
  final String? audioHash;

  /// Mitlaufende Markierung: pro gespieltem Takt `[Beginn s, Ende s, Seite, x, y, b, h]`.
  final List<dynamic>? marks;

  /// Ordner des Pakets im Eingang.
  final String dir;

  /// Kennung des Stücks in Scrivi: daran erkennt Volti dasselbe Stück wieder.
  final String id;
  final String title;
  final String artist;
  final String key;
  final int? tempo;
  final int? beats;

  /// Das PDF im Paket.
  final String pdfPath;

  /// Die `.scrivi`-Datei, aus der das Stück stammt (für „In Scrivi bearbeiten“).
  final String source;

  /// Liest ein Paket; null, wenn es (noch) nicht vollständig oder kaputt ist.
  static ScriviPackage? read(Directory dir) {
    final file = File(p.join(dir.path, ScriviInbox.packageFile));
    if (!file.existsSync()) return null;
    try {
      final j = jsonDecode(file.readAsStringSync());
      if (j is! Map || j['format'] != 'scrivi-volti') return null;
      final id = j['id'], pdf = j['pdf'], source = j['source'];
      if (id is! String || id.isEmpty || pdf is! String || source is! String) return null;
      final pdfPath = p.join(dir.path, p.basename(pdf));
      if (!File(pdfPath).existsSync()) return null;
      String text(Object? v) => v is String ? v.trim() : '';
      final audio = j['audio'];
      final audioPath = audio is String ? p.join(dir.path, p.basename(audio)) : null;
      return ScriviPackage(
        dir: dir.path,
        id: id,
        title: text(j['title']).isEmpty ? p.basenameWithoutExtension(pdf) : text(j['title']),
        artist: text(j['artist']),
        key: text(j['key']),
        tempo: j['tempo'] is num ? (j['tempo'] as num).round() : null,
        beats: j['beats'] is num ? (j['beats'] as num).round() : null,
        pdfPath: pdfPath,
        source: source,
        audioPath: audioPath != null && File(audioPath).existsSync() ? audioPath : null,
        audioHash: j['audioHash'] is String ? j['audioHash'] as String : null,
        marks: j['marks'] is List ? j['marks'] as List : null,
      );
    } catch (_) {
      return null;
    }
  }
}

class ScriviInbox {
  ScriviInbox._();

  static const folderName = 'Volti-Eingang';
  static const packageFile = 'scrivi.json';

  /// Nur am Computer: Unter Android haben Volti und Scrivi keinen gemeinsamen Ordner.
  static bool get available => Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  /// Vollständige Pakete im Eingang [inbox] (älteste zuerst).
  static List<ScriviPackage> pending(Directory inbox) {
    if (!inbox.existsSync()) return const [];
    final out = <ScriviPackage>[];
    for (final d in inbox.listSync().whereType<Directory>()) {
      final pkg = ScriviPackage.read(d);
      if (pkg != null) out.add(pkg);
    }
    return out;
  }

  /// Paket nach dem Übernehmen wegräumen.
  static Future<void> remove(ScriviPackage pkg) async {
    final d = Directory(pkg.dir);
    if (await d.exists()) await d.delete(recursive: true);
  }
}
