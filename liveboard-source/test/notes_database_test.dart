import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:realtime_auth_site/notes_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'SQLite persists changes across reopen and rejects stale writes',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final folder = await Directory.systemTemp.createTemp('liveboard-test-');
      final db = NotesDatabase(path: '${folder.path}/notes.db');
      addTearDown(() async {
        await databaseFactory.deleteDatabase(db.path);
        await folder.delete();
      });

      expect(await db.list(), isEmpty);
      await db.save('  Лекция 1\nТема: Flutter  ');
      final first = (await db.list()).single;
      expect(first.body, 'Лекция 1\nТема: Flutter');
      await (await openDatabase(db.path)).close();
      expect((await db.list()).single.body, first.body);

      await db.save('Заметка 2');
      expect((await db.list()).first.body, 'Заметка 2');
      await db.save('Изменено', original: first);
      final edited = (await db.list()).firstWhere(
        (note) => note.id == first.id,
      );
      expect(edited.body, 'Изменено');
      await expectLater(
        db.save('Старая вкладка', original: first),
        throwsStateError,
      );
      await expectLater(db.delete(first), throwsStateError);
      await db.delete(edited);
      expect((await db.list()).single.body, 'Заметка 2');
      await (await openDatabase(db.path)).close();
    },
  );

  test('Invalid notes never reach a database', () async {
    const db = NotesDatabase();
    for (final text in ['  \n ', 'x' * (noteLimit + 1), 'a\u0000b']) {
      await expectLater(db.save(text), throwsFormatException);
    }
  });

  test(
    'Supabase reads and writes only note fields and checks the version',
    () async {
      final methods = <String>[];
      final client = SupabaseClient(
        'https://example.test',
        'test-publishable-key',
        accessToken: () async => 'test-session',
        httpClient: MockClient((request) async {
          methods.add(request.method);
          expect(request.url.path, '/rest/v1/liveboard_notes');
          expect(request.headers['Authorization'], 'Bearer test-session');
          final query = request.url.queryParameters;
          if (request.method == 'GET') {
            expect(query['select'], 'id,body,updated_at');
            expect(query['order'], contains('updated_at.desc'));
            return http.Response.bytes(
              utf8.encode(
                jsonEncode([
                  {'id': 42, 'body': 'Моя запись', 'updated_at': 7},
                ]),
              ),
              200,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(query['select'], 'id');
          if (request.method != 'DELETE') {
            final data = jsonDecode(utf8.decode(request.bodyBytes)) as Map;
            expect(data.keys, unorderedEquals(['body', 'updated_at']));
            expect(data['body'], 'Проверка');
          }
          if (request.method == 'POST') {
            return http.Response(
              '{"id":42}',
              201,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(query['id'], 'eq.42');
          expect(query['updated_at'], 'eq.7');
          return http.Response(
            request.method == 'DELETE' ? '[]' : '[{"id":42}]',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final db = NotesDatabase(client: client);
      await db.save('Проверка');
      final note = (await db.list()).single;
      expect(note.body, 'Моя запись');
      await db.save('Проверка', original: note);
      await expectLater(db.delete(note), throwsStateError);
      expect(methods, ['POST', 'GET', 'PATCH', 'DELETE']);
    },
  );
}
