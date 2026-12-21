import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:realtime_auth_site/email_sign_in.dart';
import 'package:realtime_auth_site/main.dart';
import 'package:realtime_auth_site/notes.dart';
import 'package:realtime_auth_site/notes_database.dart';

class _Store extends NotesDatabase {
  final load = Completer<List<Note>>();
  bool first = true;
  bool failSave = false;
  final rows = <Note>[];

  @override
  Future<List<Note>> list() {
    if (!first) return Future.value(List.of(rows));
    first = false;
    return load.future;
  }

  @override
  Future<void> save(String text, {Note? original}) async {
    if (failSave) throw Exception('offline');
    rows.add(Note(1, text, 1));
  }

  @override
  Future<void> delete(Note note) async {
    rows.remove(note);
  }
}

void main() {
  testWidgets('Narrow Android sign-in offers local notes even when offline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 520);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const LiveboardApp(supabaseReady: false, firebaseReady: false),
    );
    await tester.pumpAndSettle();
    expect(find.text('Заметки без входа'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Email form validates before contacting Supabase', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: EmailSignIn())),
    );
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Укажите электронную почту'), findsOneWidget);
    expect(find.text('Введите пароль'), findsOneWidget);
    await tester.tap(find.text('Зарегистрироваться'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '123');
    await tester.tap(find.text('Создать аккаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Нужно хотя бы 6 символов'), findsOneWidget);
  });

  testWidgets(
    'Loading, retry, validation, failed save and deletion confirmation',
    (tester) async {
      final store = _Store();
      await tester.pumpWidget(MaterialApp(home: NotesPage(database: store)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      store.load.completeError(Exception('offline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.text('Пока нет заметок'), findsOneWidget);
      await tester.tap(find.text('Новая заметка'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Введите текст заметки'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'План занятия');
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      store.failSave = true;
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Не удалось сохранить'), findsOneWidget);
      expect(find.text('План занятия'), findsOneWidget);
      store.failSave = false;
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(store.rows.single.body, 'План занятия');
      await tester.tap(find.byTooltip('Удалить заметку'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(store.rows, hasLength(1));
      await tester.tap(find.byTooltip('Удалить заметку'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();
      expect(find.text('Пока нет заметок'), findsOneWidget);
    },
  );
}
