import 'dart:async';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/l10n.dart';
import '../../app/open_url.dart';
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
    final Directory dir;
    try {
      dir = await inbox();
    } on MissingPlatformDirectoryException {
      return; // Kein Dokumente-Ordner (z. B. Linux ohne Einrichtung): kein Eingang.
    }
    await _take(messenger, lib, dir);
  }

  /// Android: ein über „Teilen“ empfangenes Paket (ZIP mit `<Kennung>/…`) übernehmen.
  static Future<void> takeZip(BuildContext context, LibraryController lib, String zip) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final tmp = await Directory.systemTemp.createTemp('volti-eingang');
    try {
      await extractFileToDisk(zip, tmp.path);
      await _take(messenger, lib, tmp);
    } catch (_) {
      messenger?.showSnackBar(
        SnackBar(content: Text(tr('Das Paket aus Scrivi ist unlesbar.', 'The package from Scrivi cannot be read.'))),
      );
    } finally {
      if (await tmp.exists()) await tmp.delete(recursive: true);
      final f = File(zip);
      if (await f.exists()) await f.delete();
    }
  }

  static Future<void> _take(ScaffoldMessengerState? messenger, LibraryController lib, Directory dir) async {
    final titles = await lib.takeFromScrivi(dir);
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

  /// Die `.scrivi`-Datei eines Stücks (null = kein Stück aus Scrivi). Unter Android nur, wenn es
  /// von Scrivi auf einem Android-Gerät stammt (Pfad wie `/data/…`, nicht vom Computer).
  static String? sourceOf(ScoreMeta meta) {
    final s = meta.text(ScoreMeta.scriviPath);
    if (s == null) return null;
    if (ScriviInbox.available) return s;
    if (Platform.isAndroid && s.startsWith('/') && !s.contains(r'\')) return s;
    return null;
  }

  static Future<String?> sourceOfPdf(String pdfPath) async {
    if (!ScriviInbox.available && !Platform.isAndroid) return null;
    try {
      return sourceOf((await const SidecarStore().load(pdfPath)).meta);
    } catch (_) {
      return null;
    }
  }

  /// In Scrivi öffnen (über die Verknüpfung der `.scrivi`-Dateien mit Scrivi).
  static Future<void> edit(BuildContext context, String source) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    // Android: Volti kann Scrivis Dateien nicht sehen, Scrivi öffnet sie über den Link selbst
    if (Platform.isAndroid) {
      try {
        await openUrl(Uri(scheme: 'scrivi', host: 'open', queryParameters: {'path': source}));
      } catch (_) {
        messenger?.showSnackBar(
          SnackBar(content: Text(tr('Scrivi konnte nicht geöffnet werden.', 'Scrivi could not be opened.'))),
        );
      }
      return;
    }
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

  static const _incoming = MethodChannel('volti/incoming');

  void start() {
    if (Platform.isAndroid) {
      // Pakete aus Scrivi kommen über „Teilen“ (MainActivity.kt)
      _incoming.setMethodCallHandler((call) async {
        if (call.method == 'package' && call.arguments is String) _takeZip(call.arguments as String);
      });
      _incoming.invokeMethod<String>('initial').then((zip) {
        if (zip != null) _takeZip(zip);
      }, onError: (_) {});
      return;
    }
    if (!ScriviInbox.available) return;
    WidgetsBinding.instance.addObserver(this);
    Future<void>.delayed(const Duration(seconds: 2), _check);
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
  }

  void stop() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  void _takeZip(String zip) {
    final c = _context();
    if (c.mounted) ScriviLink.takeZip(c, _lib, zip);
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
