import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/core/constants/enums.dart';
import 'package:zodia/domain/entities/journal_entry.dart';
import 'package:zodia/domain/usecases/save_journal_entry_use_case.dart';
import 'package:zodia/domain/repositories/journal_entry_repository.dart';
import 'package:zodia/domain/usecases/delete_journal_entry_use_case.dart';
import 'package:zodia/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:zodia/features/journal/presentation/bloc/journal_event.dart';
import 'package:zodia/domain/usecases/watch_journal_entries_for_habit_use_case.dart';

void main() {
  late _InMemoryJournalEntryRepository repository;
  late JournalBloc bloc;

  setUp(() {
    repository = _InMemoryJournalEntryRepository();
    bloc = JournalBloc(
      saveJournalEntryUseCase: SaveJournalEntryUseCase(repository),
      watchJournalEntriesForHabitUseCase: WatchJournalEntriesForHabitUseCase(
        repository,
      ),
      deleteJournalEntryUseCase: DeleteJournalEntryUseCase(repository),
      nowBuilder: () => DateTime(2026, 4, 16, 8, 0),
    );
  });

  tearDown(() async {
    await bloc.close();
    await repository.dispose();
  });

  test('start subscribes and loads journal entries newest-first', () async {
    await repository.saveJournalEntry(
      JournalEntry(
        id: 1,
        habitId: 's-1',
        date: DateTime(2026, 4, 15),
        content: 'Older note',
        createdAt: DateTime(2026, 4, 15, 10, 0),
      ),
    );
    await repository.saveJournalEntry(
      JournalEntry(
        id: 2,
        habitId: 's-1',
        date: DateTime(2026, 4, 16),
        content: 'Today note',
        createdAt: DateTime(2026, 4, 16, 10, 0),
      ),
    );

    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 5);

    expect(bloc.state.habitId, 's-1');
    expect(bloc.state.status, JournalStatus.success);
    expect(bloc.state.entries, hasLength(2));
    expect(bloc.state.entries.first.content, 'Today note');
  });

  test('draft changed updates state content', () async {
    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);

    bloc.add(const JournalDraftChanged('A quick reflection.'));
    await pumpEventQueue();

    expect(bloc.state.draftContent, 'A quick reflection.');
  });

  test('switching habits drops the draft of the previous one', () async {
    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);
    bloc.add(const JournalDraftChanged('For habit one'));
    await pumpEventQueue();

    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);
    expect(bloc.state.draftContent, 'For habit one');

    bloc.add(const JournalStarted('s-2'));
    await pumpEventQueue(times: 3);
    expect(bloc.state.draftContent, isEmpty);
  });

  test('save creates today journal entry and clears draft', () async {
    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);
    bloc.add(const JournalDraftChanged('Today I completed my habit.'));
    await pumpEventQueue();

    bloc.add(const JournalSaveRequested());
    await pumpEventQueue(times: 6);

    expect(bloc.state.saveStatus, AsyncStatus.success);
    expect(bloc.state.draftContent, isEmpty);
    final entries = await repository.getJournalEntriesForHabit('s-1');
    expect(entries.first.content, 'Today I completed my habit.');
  });

  test('save allows multiple entries per day', () async {
    await repository.saveJournalEntry(
      JournalEntry(
        id: 1,
        habitId: 's-1',
        date: DateTime(2026, 4, 16),
        content: 'Note 1',
        createdAt: DateTime(2026, 4, 16, 9, 0),
      ),
    );
    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);
    bloc.add(const JournalDraftChanged('Note 2'));
    await pumpEventQueue();

    bloc.add(const JournalSaveRequested());
    await pumpEventQueue(times: 3);

    expect(bloc.state.saveStatus, AsyncStatus.success);
    expect(bloc.state.entries, hasLength(2));
  });

  test('update edits content and keeps id and createdAt', () async {
    final entry = JournalEntry(
      id: 7,
      habitId: 's-1',
      date: DateTime(2026, 4, 15),
      content: 'Before',
      createdAt: DateTime(2026, 4, 15, 21, 30),
    );
    await repository.saveJournalEntry(entry);
    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);
    bloc.add(const JournalDraftChanged('Unsent draft'));
    await pumpEventQueue();

    bloc.add(JournalEntryUpdated(entry, content: '  After  '));
    await pumpEventQueue(times: 5);

    expect(bloc.state.updateStatus, AsyncStatus.success);
    expect(bloc.state.draftContent, 'Unsent draft');
    final saved = (await repository.getJournalEntriesForHabit('s-1')).single;
    expect(saved, entry.copyWith(content: 'After'));
    expect(bloc.state.entries.single.content, 'After');
  });

  test('update failure reports failure and keeps the entry', () async {
    final entry = JournalEntry(
      id: 7,
      habitId: 's-1',
      date: DateTime(2026, 4, 15),
      content: 'Before',
      createdAt: DateTime(2026, 4, 15, 21, 30),
    );
    await repository.saveJournalEntry(entry);
    repository.failUpdates = true;
    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);

    bloc.add(JournalEntryUpdated(entry, content: 'After'));
    await pumpEventQueue(times: 5);

    expect(bloc.state.updateStatus, AsyncStatus.failure);
    expect((await repository.getJournalEntriesForHabit('s-1')).single, entry);
  });

  test('delete removes entry by ID', () async {
    final entry = JournalEntry(
      id: 100,
      habitId: 's-1',
      date: DateTime(2026, 4, 16),
      content: 'Delete me',
      createdAt: DateTime(2026, 4, 16, 10, 0),
    );
    await repository.saveJournalEntry(entry);

    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);

    bloc.add(JournalDeleteRequested(entry));
    await pumpEventQueue(times: 5);

    expect(bloc.state.deleteStatus, AsyncStatus.success);
    final entries = await repository.getJournalEntriesForHabit('s-1');
    expect(entries.any((e) => e.id == 100), isFalse);
  });

  test('undo delete restores the recently deleted entry', () async {
    final entry = JournalEntry(
      id: 100,
      habitId: 's-1',
      date: DateTime(2026, 4, 16),
      content: 'Restore me',
      createdAt: DateTime(2026, 4, 16, 10, 0),
    );
    await repository.saveJournalEntry(entry);

    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);

    bloc.add(JournalDeleteRequested(entry));
    await pumpEventQueue(times: 5);

    var entries = await repository.getJournalEntriesForHabit('s-1');
    expect(entries.any((e) => e.id == 100), isFalse);
    expect(bloc.state.recentlyDeletedEntry, entry);

    bloc.add(const JournalDeleteUndoRequested());
    await pumpEventQueue(times: 5);

    entries = await repository.getJournalEntriesForHabit('s-1');
    expect(entries.single, entry);
    expect(bloc.state.undoDeleteStatus, AsyncStatus.success);
    expect(bloc.state.recentlyDeletedEntry, isNull);
  });

  test('deleted entry remains removed when undo is not requested', () async {
    final entry = JournalEntry(
      id: 100,
      habitId: 's-1',
      date: DateTime(2026, 4, 16),
      content: 'Delete me permanently',
      createdAt: DateTime(2026, 4, 16, 10, 0),
    );
    await repository.saveJournalEntry(entry);

    bloc.add(const JournalStarted('s-1'));
    await pumpEventQueue(times: 3);

    bloc.add(JournalDeleteRequested(entry));
    await pumpEventQueue(times: 5);

    final entries = await repository.getJournalEntriesForHabit('s-1');
    expect(entries, isEmpty);
    expect(bloc.state.recentlyDeletedEntry, entry);
  });
}

class _InMemoryJournalEntryRepository implements JournalEntryRepository {
  final List<JournalEntry> _entries = <JournalEntry>[];
  final Map<String, StreamController<List<JournalEntry>>> _controllers =
      <String, StreamController<List<JournalEntry>>>{};
  int _idCounter = 1000;
  bool failUpdates = false;

  Future<void> dispose() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForHabit(String habitId) async {
    return _sortedEntries(habitId);
  }

  @override
  Stream<List<JournalEntry>> watchJournalEntriesForHabit(String habitId) {
    final controller = _controllers.putIfAbsent(
      habitId,
      () => StreamController<List<JournalEntry>>.broadcast(),
    );
    scheduleMicrotask(() {
      if (!controller.isClosed) {
        controller.add(_sortedEntries(habitId));
      }
    });
    return controller.stream;
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required DateTime date,
  }) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _entries
        .where((e) => e.habitId == habitId && e.date == normalizedDate)
        .toList();
  }

  @override
  Future<void> saveJournalEntry(JournalEntry entry) async {
    var toSave = entry;
    if (toSave.id == 0) {
      toSave = toSave.copyWith(id: ++_idCounter);
    }
    _entries.add(toSave);
    _emit(entry.habitId);
  }

  @override
  Future<void> updateJournalEntry(JournalEntry entry) async {
    if (failUpdates) throw StateError('update failed');
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) _entries[index] = entry;
    _emit(entry.habitId);
  }

  @override
  Future<void> deleteJournalEntryById(int id) async {
    final entry = _entries.where((e) => e.id == id).firstOrNull;
    if (entry != null) {
      _entries.removeWhere((e) => e.id == id);
      _emit(entry.habitId);
    }
  }

  @override
  Future<void> deleteJournalEntriesForHabit(String habitId) async {
    _entries.removeWhere((e) => e.habitId == habitId);
    _emit(habitId);
  }

  List<JournalEntry> _sortedEntries(String habitId) {
    final list = _entries.where((e) => e.habitId == habitId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  void _emit(String habitId) {
    final controller = _controllers[habitId];
    if (controller == null || controller.isClosed) {
      return;
    }
    controller.add(_sortedEntries(habitId));
  }
}
