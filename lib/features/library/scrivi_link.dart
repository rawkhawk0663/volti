import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/l10n.dart';
import '../../core/library/score_meta.dart';
import '../../core/library/scrivi_inbox.dart';
import '../../core/library/sidecar_store.dart';
import 'library_controller.dart';

/// Verbindung zu Scrivi (Noten schreiben): Stücke aus dem Eingang übernehmen und
/// „In Scrivi bearbeiten“ (die `.scrivi`-Datei öffnen; Scrivi öffnet sie im laufenden Fenster).
class ScriviLink {
  ScriviLink._();

  static Future<Directory> inbox() async =>
      Directory(p.join((await getApplicationDocumentsDirectory()).path, ScriviInbox.folderName));

  /// Eingang prüfen und eine kurze Meldung zeigen, wenn etwas übernommen wurde.
  static Future<void> check(BuildContext context, LibraryController lib) async {
    if (!ScriviInbox.available) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final titles = await lib.takeFromScrivi(await inbox());
    if (titles.isEmpty || messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.edit_note_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tr('Aus Scrivi übernommen: ${titles.join(', ')}', 'Taken over from Scrivi: ${titles.join(', ')}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Die `.scrivi`-Datei eines Stücks (null = kein Stück aus Scrivi oder nicht am Computer).
  static String? sourceOf(ScoreMeta meta) => ScriviInbox.available ? meta.text(ScoreMeta.scriviPath) : null;

  static Future<String?> sourceOfPdf(String pdfPath) async {
    if (!ScriviInbox.available) return null;
    try {
      return sourceOf((await const SidecarStore().load(pdfPath)).meta);
    } catch (_) {
      return null;
    }
  }

  /// In Scrivi öffnen (über die Verknüpfung der `.scrivi`-Dateien mit Scrivi).
  static Future<void> edit(BuildContext context, String source) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (!await File(source).exists()) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(tr('Die Scrivi-Datei wurde nicht gefunden: $source', 'The Scrivi file was not found: $source')),
        ),
      );
      return;
    }
    try {
      if (Platform.isWindows) {
        await Process.start('explorer.exe', [source]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [source]);
      } else {
        await Process.start('xdg-open', [source]);
      }
    } catch (_) {
      messenger?.showSnackBar(
        SnackBar(content: Text(tr('Scrivi konnte nicht geöffnet werden.', 'Scrivi could not be opened.'))),
      );
    }
  }
}

/// Prüft den Eingang beim Start, wenn Volti wieder nach vorne kommt, und alle 15 Sekunden.
class ScriviWatcher with WidgetsBindingObserver {
  ScriviWatcher(this._context, this._lib);
  final BuildContext Function() _context;
  final LibraryController _lib;
  Timer? _timer;

  void start() {
    if (!ScriviInbox.available) return;
    WidgetsBinding.instance.addObserver(this);
    Future<void>.delayed(const Duration(seconds: 2), _check);
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
  }

  void stop() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  void _check() {
    final c = _context();
    if (c.mounted) ScriviLink.check(c, _lib);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }
}
