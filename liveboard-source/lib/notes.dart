import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'notes_database.dart';

class NotesButton extends StatelessWidget {
  const NotesButton({super.key, this.database = const NotesDatabase()});

  final NotesDatabase database;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => NotesPage(database: database)),
    ),
    icon: Icon(
      database.isCloud ? Icons.cloud_outlined : Icons.edit_note_rounded,
    ),
    label: Text(database.isCloud ? 'Мои заметки' : 'Заметки без входа'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key, this.database = const NotesDatabase()});

  final NotesDatabase database;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  late Future<List<Note>> _notes = widget.database.list();

  void _reload() {
    final pending = widget.database.list();
    setState(() {
      _notes = pending;
    });
  }

  Future<void> _edit([Note? note]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _NoteEditor(database: widget.database, note: note),
      ),
    );
    if (!mounted) return;
    if (changed == true || note != null) _reload();
  }

  Future<void> _delete(Note note) async {
    final confirmed = await _confirm(
      context,
      'Удалить заметку?',
      'Восстановить её не получится.',
      'Удалить',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.database.delete(note);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? 'Заметка уже изменилась. Список обновлён.'
                : 'Не удалось удалить заметку. Попробуйте ещё раз.',
          ),
        ),
      );
    }
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final addButton = FilledButton.icon(
      onPressed: () => _edit(),
      icon: const Icon(Icons.add_rounded),
      label: const Text('Новая заметка'),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.database.isCloud ? 'Мои заметки' : 'Заметки'),
        actions: [
          IconButton(
            tooltip: 'Обновить список',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.database.isCloud
                              ? 'Заметки видны только вам и доступны после входа.'
                              : kIsWeb
                              ? 'Хранятся только в этом браузере'
                              : 'Хранятся только на этом устройстве',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      if (wide) ...[const SizedBox(width: 16), addButton],
                    ],
                  ),
                ),
                Expanded(
                  child: FutureBuilder<List<Note>>(
                    future: _notes,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done &&
                          !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Загрузка заметок',
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                const Text(
                                  'Не удалось открыть заметки',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: _reload,
                                  child: const Text('Повторить'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final notes = snapshot.requireData;
                      if (notes.isEmpty) {
                        return const Center(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Icon(Icons.note_alt_outlined, size: 36),
                                SizedBox(height: 12),
                                Text(
                                  'Пока нет заметок',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        itemCount: notes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          final date = DateTime.fromMillisecondsSinceEpoch(
                            note.updatedAt,
                          );
                          final locale = MaterialLocalizations.of(context);
                          final time = locale.formatTimeOfDay(
                            TimeOfDay.fromDateTime(date),
                            alwaysUse24HourFormat: true,
                          );
                          return Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              side: const BorderSide(color: Color(0xFFE7E8EF)),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              key: ValueKey(note.id),
                              contentPadding: const EdgeInsets.fromLTRB(
                                16,
                                8,
                                8,
                                8,
                              ),
                              title: Text(
                                note.body,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${locale.formatMediumDate(date)} · $time',
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: 'Удалить заметку',
                                onPressed: () => _delete(note),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                              onTap: () => _edit(note),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                if (!wide)
                  Padding(padding: const EdgeInsets.all(20), child: addButton),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({required this.database, required this.note});

  final NotesDatabase database;
  final Note? note;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _controller = TextEditingController(text: widget.note?.body);
  final _focus = FocusNode();
  bool _saving = false;
  bool _dirty = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_controller.text.trim().isEmpty) {
      setState(() => _error = 'Введите текст заметки');
      _focus.requestFocus();
      return;
    }
    _focus.unfocus();
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.database.save(_controller.text, original: widget.note);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = switch (error) {
          StateError() =>
            'Заметка уже изменилась. Скопируйте текст и откройте её заново.',
          FormatException() => 'Проверьте длину и символы в тексте',
          _ => 'Не удалось сохранить заметку. Попробуйте ещё раз.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: !_saving && !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _saving) return;
        final discard = await _confirm(
          context,
          'Выйти без сохранения?',
          'Изменения будут потеряны.',
          'Выйти',
        );
        if (discard && context.mounted) Navigator.pop(context, false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.note == null ? 'Новая заметка' : 'Изменить заметку',
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextField(
                    controller: _controller,
                    focusNode: _focus,
                    enabled: !_saving,
                    minLines: 6,
                    maxLines: 12,
                    maxLength: noteLimit,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Текст заметки',
                      alignLabelWithHint: true,
                      errorText: _error,
                      errorMaxLines: 5,
                    ),
                    onChanged: (value) {
                      final dirty = value != (widget.note?.body ?? '');
                      if (_dirty == dirty && _error == null) return;
                      setState(() {
                        _dirty = dirty;
                        _error = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Сохранение…' : 'Сохранить'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String message,
  String action,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}
