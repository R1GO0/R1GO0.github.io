import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const noteLimit = 2000;

class Note {
  const Note(this.id, this.body, this.updatedAt);

  final int id;
  final String body;
  final int updatedAt;
}

class NotesDatabase {
  const NotesDatabase({this.path = 'liveboard.db', this.client});

  final String path;
  final SupabaseClient? client;

  bool get isCloud => client != null;

  // sqflite reuses one open connection per path. A failed open can be retried.
  Future<Database> _open() => openDatabase(
    path,
    version: 1,
    onCreate: (db, _) => db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        body TEXT NOT NULL CHECK (length(trim(body)) > 0),
        updated_at INTEGER NOT NULL
      )
    '''),
  );

  Future<List<Note>> list() async {
    final remote = client;
    final rows = remote == null
        ? await (await _open()).query(
            'notes',
            orderBy: 'updated_at DESC, id DESC',
          )
        : await remote
              .from('liveboard_notes')
              .select('id, body, updated_at')
              .order('updated_at', ascending: false)
              .order('id', ascending: false);
    return [
      for (final row in rows)
        Note(row['id'] as int, row['body'] as String, row['updated_at'] as int),
    ];
  }

  Future<void> save(String text, {Note? original}) async {
    final body = text.trim();
    if (body.isEmpty ||
        body.contains('\u0000') ||
        body.runes.length > noteLimit) {
      throw const FormatException('Проверьте текст заметки');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final values = {
      'body': body,
      'updated_at': original?.updatedAt == now ? now + 1 : now,
    };
    final remote = client;
    if (remote != null) {
      // Supabase derives ownership from the signed-in user, never from form input.
      if (original == null) {
        await remote
            .from('liveboard_notes')
            .insert(values)
            .select('id')
            .single();
      } else {
        final rows = await remote
            .from('liveboard_notes')
            .update(values)
            .eq('id', original.id)
            .eq('updated_at', original.updatedAt)
            .select('id');
        if (rows.isEmpty) throw StateError('Заметка уже изменилась');
      }
      return;
    }
    final db = await _open();
    if (original == null) {
      await db.insert('notes', values);
      return;
    }
    final changed = await db.update(
      'notes',
      values,
      where: 'id = ? AND updated_at = ?',
      whereArgs: [original.id, original.updatedAt],
    );
    if (changed != 1) throw StateError('Заметка уже изменилась');
  }

  Future<void> delete(Note note) async {
    final remote = client;
    if (remote != null) {
      final rows = await remote
          .from('liveboard_notes')
          .delete()
          .eq('id', note.id)
          .eq('updated_at', note.updatedAt)
          .select('id');
      if (rows.isEmpty) throw StateError('Заметка уже изменилась');
      return;
    }
    final db = await _open();
    final changed = await db.delete(
      'notes',
      where: 'id = ? AND updated_at = ?',
      whereArgs: [note.id, note.updatedAt],
    );
    if (changed != 1) throw StateError('Заметка уже изменилась');
  }
}
