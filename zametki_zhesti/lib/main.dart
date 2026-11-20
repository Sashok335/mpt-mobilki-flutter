import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/notes_cubit.dart';
import 'cubit/notes_state.dart';

void main() {
  runApp(
    BlocProvider(create: (context) => NotesCubit(), child: const NotesApp()),
  );
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Заметки',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const NotesPage(),
    );
  }
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _editingController = TextEditingController();
  int? _editingIndex;

  void _saveNote() {
    final text = _controller.text.trim();

    if (text.isEmpty) {
      return;
    }

    context.read<NotesCubit>().addNote(text);
    if (_editingIndex != null) {
      setState(() => _editingIndex = _editingIndex! + 1);
    }
    _controller.clear();

    FocusScope.of(context).unfocus();
  }

  void _startEditing(int index) {
    setState(() {
      _editingIndex = index;
      _editingController.text = context
          .read<NotesCubit>()
          .state
          .notes[index]
          .text;
    });
  }

  void _showNote(Note note) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Просмотр заметки'),
        scrollable: true,
        content: SelectableText(note.text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  void _finishEditing() {
    final index = _editingIndex;
    final text = _editingController.text.trim();

    if (index == null) {
      return;
    }

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заметка не может быть пустой')),
      );
      return;
    }

    context.read<NotesCubit>().updateNote(index, text);

    setState(() {
      _editingIndex = null;
      _editingController.clear();
    });

    FocusScope.of(context).unfocus();
  }

  void _cancelEditing() {
    setState(() {
      _editingIndex = null;
      _editingController.clear();
    });

    FocusScope.of(context).unfocus();
  }

  void _deleteNote(int index) {
    setState(() {
      if (_editingIndex == index) {
        _editingIndex = null;
        _editingController.clear();
      } else if (_editingIndex != null && _editingIndex! > index) {
        _editingIndex = _editingIndex! - 1;
      }
    });

    context.read<NotesCubit>().deleteNote(index);
  }

  @override
  void dispose() {
    _controller.dispose();
    _editingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мои заметки')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Новая заметка',
                  hintText: 'Напишите что-нибудь...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveNote,
                  child: const Text('Сохранить'),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: BlocBuilder<NotesCubit, NotesState>(
                  builder: (context, state) {
                    return state.notes.isEmpty
                        ? const Center(child: Text('Пока заметок нет'))
                        : ListView.separated(
                            itemCount: state.notes.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final note = state.notes[index];
                              final isEditing = _editingIndex == index;

                              return Dismissible(
                                key: ValueKey(note.id),
                                background: Container(
                                  color: Colors.green.shade100,
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: const Icon(Icons.star_outline),
                                ),
                                secondaryBackground: Container(
                                  color: Colors.red.shade100,
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: const Icon(Icons.delete_outline),
                                ),
                                confirmDismiss: (direction) async {
                                  if (direction ==
                                      DismissDirection.startToEnd) {
                                    context.read<NotesCubit>().setImportant(
                                      index,
                                      false,
                                    );
                                    return false; // Свайп вправо снимает важность, но не удаляет.
                                  }
                                  return true;
                                },
                                onDismissed: (_) {
                                  final currentIndex = context
                                      .read<NotesCubit>()
                                      .state
                                      .notes
                                      .indexWhere((item) => item.id == note.id);
                                  if (currentIndex != -1) {
                                    _deleteNote(currentIndex);
                                  }
                                },
                                child: GestureDetector(
                                  onTap: isEditing
                                      ? null
                                      : () => _showNote(note),
                                  onDoubleTap: isEditing
                                      ? null
                                      : () => context
                                            .read<NotesCubit>()
                                            .setImportant(index, true),
                                  onLongPress: isEditing
                                      ? null
                                      : () => _startEditing(index),
                                  child: Card(
                                    color: note.isImportant
                                        ? Colors.amber.shade100
                                        : null,
                                    child: ListTile(
                                      leading: Icon(
                                        note.isImportant
                                            ? Icons.star
                                            : Icons.description_outlined,
                                        color: note.isImportant
                                            ? Colors.amber.shade800
                                            : null,
                                      ),
                                      title: _editingIndex == index
                                          ? TextField(
                                              controller: _editingController,
                                              autofocus: true,
                                              maxLines: null,
                                              decoration: const InputDecoration(
                                                border: InputBorder.none,
                                                isDense: true,
                                                contentPadding: EdgeInsets.zero,
                                              ),
                                            )
                                          : Text(
                                              note.text,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                      trailing: _editingIndex == index
                                          ? Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  tooltip: 'Сохранить',
                                                  icon: const Icon(Icons.check),
                                                  onPressed: _finishEditing,
                                                ),
                                                IconButton(
                                                  tooltip: 'Отмена',
                                                  icon: const Icon(Icons.close),
                                                  onPressed: _cancelEditing,
                                                ),
                                              ],
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  tooltip: 'Редактировать',
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                  ),
                                                  onPressed: () =>
                                                      _startEditing(index),
                                                ),
                                                IconButton(
                                                  tooltip: 'Удалить',
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                  ),
                                                  onPressed: () =>
                                                      _deleteNote(index),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
