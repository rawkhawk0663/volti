import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:volti/core/app_settings.dart';
import 'package:volti/core/teaching/student.dart';
import 'package:volti/features/library/library_controller.dart';
import 'package:volti/features/teaching/todo_widgets.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('volti_todo'));
  tearDown(() => dir.deleteSync(recursive: true));

  testWidgets('„Für“: „Allgemein“ verschwindet beim Antippen, Tippen sucht nach Namen', (t) async {
    final lib = await t.runAsync(() async {
      final data = Directory(p.join(dir.path, 'data'))..createSync();
      final l = LibraryController(await AppSettings.loadFrom(Directory(p.join(dir.path, 'cfg'))), root: data.path);
      await l.init();
      await l.saveStudent(Student.create('Lea Graf'));
      await l.saveStudent(Student.create('Noah Keller'));
      return l;
    });
    t.view.physicalSize = const Size(1000, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showTodoDialog(context, lib!, chooseStudent: true),
              child: const Text('auf'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('auf'));
    await t.pumpAndSettle();
    final field = find.descendant(of: find.byType(DropdownMenu<String?>), matching: find.byType(TextField));
    String text() => t.widget<TextField>(field).controller!.text;
    expect(text(), 'Allgemein');

    await t.tap(field);
    await t.pumpAndSettle();
    expect(text(), isEmpty, reason: '„Allgemein“ ist weg, man kann gleich tippen');

    await t.enterText(field, 'kel');
    await t.pumpAndSettle();
    expect(find.widgetWithText(MenuItemButton, 'Keller Noah'), findsOneWidget);
    expect(find.widgetWithText(MenuItemButton, 'Graf Lea'), findsNothing, reason: 'nur Passendes');
    await t.tap(find.widgetWithText(MenuItemButton, 'Keller Noah'));
    await t.pumpAndSettle();
    expect(text(), 'Keller Noah');

    // Feld verlassen: Die Wahl bleibt stehen.
    await t.tap(find.text('Was ist zu tun?'));
    await t.pumpAndSettle();
    expect(text(), 'Keller Noah');
  });
}
