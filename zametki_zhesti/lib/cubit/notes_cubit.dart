import 'package:flutter_bloc/flutter_bloc.dart';

import 'notes_state.dart';

class NotesCubit extends Cubit<NotesState> {
  int _nextId = 0;

  NotesCubit() : super(NotesState());

  void addNote(String note) {
    emit(
      NotesState(
        notes: [
          Note(id: _nextId++, text: note),
          ...state.notes,
        ],
      ),
    );
  }

  void updateNote(int index, String note) {
    final notes = List<Note>.of(state.notes);
    notes[index] = notes[index].copyWith(text: note);
    emit(NotesState(notes: notes));
  }

  void setImportant(int index, bool isImportant) {
    final notes = List<Note>.of(state.notes);
    notes[index] = notes[index].copyWith(isImportant: isImportant);
    emit(NotesState(notes: notes));
  }

  void deleteNote(int index) {
    final notes = List<Note>.of(state.notes)..removeAt(index);
    emit(NotesState(notes: notes));
  }
}
