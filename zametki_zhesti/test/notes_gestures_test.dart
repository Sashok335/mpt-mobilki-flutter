import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zametki_app/cubit/notes_cubit.dart';
import 'package:zametki_app/main.dart';

Future<NotesCubit> openNotes(WidgetTester tester, List<String> texts) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final cubit = NotesCubit();
  for (final text in texts) {
    cubit.addNote(text);
  }
  addTearDown(cubit.close);
  await tester.pumpWidget(
    BlocProvider.value(value: cubit, child: const NotesApp()),
  );
  return cubit;
}

Future<void> doubleTapNote(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Обычное нажатие открывает весь текст', (tester) async {
    final text = List.filled(20, 'Длинная заметка').join('\n');
    await openNotes(tester, [text]);
    await tester.tap(find.text(text));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      text,
    );
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Двойное нажатие отмечает важность без просмотра', (
    tester,
  ) async {
    final cubit = await openNotes(tester, ['Заметка']);
    await doubleTapNote(tester, 'Заметка');
    expect(cubit.state.notes.single.isImportant, isTrue);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(tester.widget<Card>(find.byType(Card)).color, Colors.amber.shade100);
    expect(find.byType(AlertDialog), findsNothing);
    await doubleTapNote(tester, 'Заметка');
    expect(cubit.state.notes.single.isImportant, isTrue);
  });

  testWidgets('Долгое нажатие позволяет сохранить новый текст', (tester) async {
    final cubit = await openNotes(tester, ['Старый текст']);
    cubit.setImportant(0, true);
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Старый текст'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Новый текст');
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(find.text('Новый текст'), findsOneWidget);
    expect(cubit.state.notes.single.text, 'Новый текст');
    expect(cubit.state.notes.single.isImportant, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Свайп влево удаляет только выбранную заметку', (tester) async {
    final cubit = await openNotes(tester, ['Одинаковая', 'Одинаковая']);
    final remainingId = cubit.state.notes.last.id;
    await tester.drag(find.byType(Dismissible).first, const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(cubit.state.notes.single.id, remainingId);
    expect(find.byType(Dismissible), findsOneWidget);
    await tester.drag(find.byType(Dismissible), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Пока заметок нет'), findsOneWidget);
  });

  testWidgets('Свайп вправо снимает важность и оставляет заметку', (
    tester,
  ) async {
    final cubit = await openNotes(tester, ['Заметка']);
    await doubleTapNote(tester, 'Заметка');
    await tester.drag(find.byType(Dismissible), const Offset(700, 0));
    await tester.pumpAndSettle();
    expect(cubit.state.notes.single.isImportant, isFalse);
    expect(find.text('Заметка'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);
    await tester.drag(find.byType(Dismissible), const Offset(700, 0));
    await tester.pumpAndSettle();
    expect(cubit.state.notes, hasLength(1));
  });

  testWidgets(
    'Добавление во время редактирования не меняет выбранную заметку',
    (tester) async {
      final cubit = await openNotes(tester, ['Первая']);
      await tester.longPress(find.text('Первая'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Изменена');
      await tester.enterText(find.byType(TextField).first, 'Вторая');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Сохранить'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(cubit.state.notes.map((note) => note.text), [
        'Вторая',
        'Изменена',
      ]);
    },
  );

  testWidgets('Пустое изменение отклоняется, отмена сохраняет исходный текст', (
    tester,
  ) async {
    final cubit = await openNotes(tester, ['Исходный текст']);
    await tester.longPress(find.text('Исходный текст'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '   ');
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(find.text('Заметка не может быть пустой'), findsOneWidget);
    expect(cubit.state.notes.single.text, 'Исходный текст');
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Исходный текст'), findsOneWidget);
  });
}
