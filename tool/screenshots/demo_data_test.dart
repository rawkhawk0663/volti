// Erfundene Beispieldaten für die Bildschirmfotos im README (`bilder/`).
//
// DEMO_PDFS=<Ordner mit den PDFs aus make_music.py> \
// DEMO_ROOT=~/.local/share/app.volti.volti flutter test tool/screenshots/demo_data_test.dart
//
// Achtung: DEMO_ROOT wird zuerst ganz gelöscht. Seiten zählen ab 1.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:volti/core/app_settings.dart';
import 'package:volti/core/ink/score_annotations.dart';
import 'package:volti/core/ink/stamp.dart';
import 'package:volti/core/ink/stroke.dart';
import 'package:volti/core/ink/text_note.dart';
import 'package:volti/core/library/sidecar_store.dart';
import 'package:volti/core/teaching/student.dart';
import 'package:volti/core/teaching/todo.dart';
import 'package:volti/features/library/library_controller.dart';

final _src = Platform.environment['DEMO_PDFS']!;
final _root = Platform.environment['DEMO_ROOT']!;
final _now = DateTime.now().toUtc();
String _id() => const Uuid().v4();

Stroke _stroke(int page, InkTool tool, int color, double width, List<(double, double)> pts) => Stroke(
  id: _id(),
  page: page,
  tool: tool,
  color: color,
  width: width,
  points: [for (final (x, y) in pts) InkPoint(x, y, tool == InkTool.highlighter ? 0.5 : 0.55)],
  createdAt: _now,
);

/// Handgezeichnete Ellipse (leicht unregelmässig).
List<(double, double)> _ellipse(double cx, double cy, double rx, double ry) {
  final r = math.Random(3);
  return [
    for (var i = 0; i <= 46; i++)
      (
        cx + rx * (1 + (r.nextDouble() - .5) * .04) * math.cos(i / 44 * 2 * math.pi - 0.4),
        cy + ry * (1 + (r.nextDouble() - .5) * .06) * math.sin(i / 44 * 2 * math.pi - 0.4),
      ),
  ];
}

Stamp _stamp(int glyph, double x, double y, {double size = 0.04, int color = 0xFF1B1B1B}) =>
    Stamp(id: _id(), page: 1, x: x, y: y, glyph: glyph, size: size, color: color, createdAt: _now);

TextNote _text(
  String t,
  double x,
  double y, {
  int color = 0xFFC62828,
  int bg = TextNote.noBackground,
  double size = 0.022,
}) => TextNote(id: _id(), page: 1, x: x, y: y, text: t, size: size, color: color, background: bg, createdAt: _now);

void main() {
  test('Beispieldaten', () async {
    final root = Directory(_root);
    if (root.existsSync()) root.deleteSync(recursive: true);
    root.createSync(recursive: true);
    final settings = await AppSettings.loadFrom(root);
    await settings.setFlag('helpShown', true);
    await settings.setFlag('teaching', true);
    await settings.setText('themeMode', Platform.environment['DEMO_THEME'] ?? 'dark');
    await settings.setText('language', 'de');
    final lib = LibraryController(settings, root: p.join(root.path, 'Bibliothek'));
    await lib.init();

    final gd = await lib.createFolder('Gottesdienst');
    final unt = await lib.createFolder('Unterricht');
    final band = await lib.createFolder('Band');
    final pieces = <String, (String, String, String, int, String?)>{
      // Datei: Titel, Komponist, Tonart, Tempo, Ordner
      'Morgenlicht': ('Morgenlicht', 'Lena Brunner', 'G', 72, gd.id),
      'Hoffnung_G': ('Hoffnung', 'Daniel Frei', 'G', 66, gd.id),
      'Hoffnung_A': ('Hoffnung', 'Daniel Frei', 'A', 66, gd.id),
      'Sonntagslied': ('Sonntagslied', 'Daniel Frei', 'C', 80, gd.id),
      'Etuede_3': ('Etüde Nr. 3', 'Jonas Graf', 'Am', 90, unt.id),
      'Kleine_Romanze': ('Kleine Romanze', 'Sara Keller', 'Em', 76, unt.id),
      'Blues_in_E': ('Shuffle in E', 'Übung', 'Em', 96, unt.id),
      'Nach_Hause': ('Nach Hause', 'Marco Steiner', 'D', 112, band.id),
      'Lichtblick': ('Lichtblick', 'Lena Brunner', 'F', 120, band.id),
      'Abend_am_See': ('Abend am See', 'Marco Steiner', 'D', 132, null),
    };
    for (final e in pieces.entries) {
      final (title, composer, key, tempo, folder) = e.value;
      await lib.importPdfs([p.join(_src, '${e.key}.pdf')], folder: folder);
      final entry = lib.scores.firstWhere((s) => p.basename(s.path).startsWith(e.key));
      await lib.updateMeta(entry, {'title': title, 'composer': composer, 'key': key, 'tempo': tempo});
    }
    final morgen = lib.scores.firstWhere((s) => p.basename(s.path).startsWith('Morgenlicht'));
    // Anmerkungen auf „Morgenlicht“
    const red = 0xFFC62828, blue = 0xFF1565C0;
    await const SidecarStore().save(
      morgen.path,
      annotations: ScoreAnnotations(
        [
          _stroke(1, InkTool.highlighter, 0x99FFE066, 0.016, [(0.14, 0.192), (0.62, 0.192)]),
          _stroke(1, InkTool.highlighter, 0x8077DD99, 0.016, [(0.08, 0.425), (0.40, 0.425)]),
          _stroke(1, InkTool.pen, red, 0.003, _ellipse(0.665, 0.355, 0.075, 0.035)),
          _stroke(1, InkTool.pen, 0xFF1B1B1B, 0.0025, [(0.30, 0.254), (0.52, 0.246)]),
          _stroke(1, InkTool.pen, 0xFF1B1B1B, 0.0025, [(0.30, 0.254), (0.52, 0.262)]),
          _stroke(1, InkTool.pen, blue, 0.003, [
            for (var i = 0; i <= 24; i++) (0.12 + i * 0.008, 0.905 + 0.004 * math.sin(i / 2.5)),
          ]),
        ],
        [
          _text('Capo 2', 0.08, 0.042, color: red, size: 0.026),
          _text(
            'Schluss: ritardando, letzten Akkord lang klingen lassen',
            0.08,
            0.875,
            color: 0xFF1B1B1B,
            bg: 0x99FFE066,
          ),
          _text('2. Mal leise!', 0.62, 0.398, color: red, size: 0.024),
        ],
        [
          _stamp(0xE520, 0.13, 0.172),
          _stamp(0xE52D, 0.14, 0.475),
          _stamp(0xE522, 0.38, 0.712, color: red),
          _stamp(0xE4C0, 0.895, 0.585, size: 0.06),
        ],
      ),
    );

    // Setlists
    final sunday = await lib.createSetlist('Gottesdienst 13. Dezember');
    String rel(String f) => lib.scores.firstWhere((s) => p.basename(s.path).startsWith(f)).path;
    await lib.addToSetlist(sunday, [
      for (final f in ['Morgenlicht', 'Hoffnung_A', 'Sonntagslied']) lib.scores.firstWhere((s) => s.path == rel(f)),
    ]);
    final gig = await lib.createSetlist('Konzert Kulturhaus');
    await lib.addToSetlist(gig, [
      for (final f in ['Nach_Hause', 'Lichtblick', 'Abend_am_See']) lib.scores.firstWhere((s) => s.path == rel(f)),
    ]);

    // Unterricht
    final today = DateTime.now();
    final wd = today.weekday;
    final people = [
      ('Lea Graf', 'Gitarre', '13:30', 'P5', DateTime(2016, 3, 14)),
      ('Noah Keller', 'E-Gitarre', '14:00', 'S2', DateTime(2012, 12, 15)),
      ('Mia Brunner', 'Gitarre', '14:30', 'P3', DateTime(2018, 5, 2)),
      ('Elias Frei', 'E-Bass', '15:05', 'B1', DateTime(2013, 7, 21)),
      ('Sofia Steiner', 'Gitarre', '15:40', 'P6', DateTime(2015, 12, 11)),
      ('Luca Meier', 'E-Gitarre', '16:15', 'R3', DateTime(2011, 9, 30)),
      ('Emma Huber', 'Gitarre', '16:50', 'P4', DateTime(2017, 1, 8)),
      ('Jan Schmid', 'Gitarre', '17:25', 'S1', DateTime(2014, 4, 19)),
    ];
    final etude = lib.scores.firstWhere((s) => s.path == rel('Etuede_3'));
    final romanze = lib.scores.firstWhere((s) => s.path == rel('Kleine_Romanze'));
    final shuffle = lib.scores.firstWhere((s) => s.path == rel('Blues_in_E'));
    String relPath(String abs) => p.relative(abs, from: lib.root);
    var n = 0;
    for (final (name, instr, time, level, bday) in people) {
      final s = await lib.createStudent(name);
      s
        ..instrument = instr
        ..weekday = wd
        ..time = time
        ..duration = 30
        ..place = 'Musikschule Seetal'
        ..birthday = bday
        ..level = level
        ..levelYear = 2026
        ..playingSince = DateTime(2026 - 1 - n % 4, 8 + n % 3, 15)
        ..email = '${name.split(' ').first.toLowerCase()}@example.com'
        ..mother.email = 'familie.${name.split(' ').last.toLowerCase()}@example.com'
        ..mother.phone = '079 123 45 ${(10 + n).toString().padLeft(2, '0')}'
        ..touch();
      for (final piece in [etude, romanze, if (instr.startsWith('E')) shuffle]) {
        s.putPiece(StudentPiece.create(relPath(piece.path)));
      }
      for (var w = 1; w <= 6; w++) {
        final l = Lesson.create(today.subtract(Duration(days: 7 * w)))
          ..content =
              '• Etüde Nr. 3, Takt 1–16\n• Wechselschlag langsam mit Metronom (60)\n• Akkorde G – C – D sauber wechseln'
          ..homework = '• Etüde Takt 9–16 täglich 10 Minuten\n• Tonleiter G-Dur, 1. Lage';
        if (w == 3 && n.isEven) l.status = LessonStatus.excused;
        s.putLesson(l);
      }
      if (n < 3) {
        s.putLesson(
          Lesson.create(today)
            ..content = '• Kleine Romanze: Anfang bis A\n• Barré auf dem 2. Bund'
            ..homework = '• Romanze bis A auswendig\n• Barré-Übung 3× täglich',
        );
      }
      s.putMemo(StudentNote.create(title: 'Infos', text: 'Spielt gern Lieder aus der Band. Ziel: Vorspiel im März.'));
      await lib.saveStudent(s);
      n++;
    }
    final lea = lib.students.firstWhere((s) => s.name == 'Lea Graf');
    await lib.saveTodo(Todo.create('Noten für das Vorspiel kopieren', due: today.add(const Duration(days: 2))));
    await lib.saveTodo(Todo.create('Saiten wechseln', due: today, student: lea.id));
    await lib.saveTodo(Todo.create('Elterngespräch planen', due: today.add(const Duration(days: 6))));
  });
}
