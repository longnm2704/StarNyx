import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';

/// A starter habit ready to be saved: copy already localized, reminder
/// time (`HH:mm`) already chosen on the reminder setup step (STX-U022).
/// [reminderEnabled] is false when the user skipped reminders (the habit is
/// then saved without a time, like the habit form does).
typedef OnboardingHabitDraft = ({
  String title,
  String description,
  String icon,
  String color,
  String reminderTime,
  bool reminderEnabled,
});

/// Creates every draft (daily reminder on unless skipped) and schedules it
/// the same way the habit form does (`CreateHabitUseCase` +
/// `onHabitSaved`).
///
/// All-or-nothing: if any step fails, habits created so far are removed with
/// [deleteOnboardingHabits] and the error is rethrown.
Future<List<Habit>> createOnboardingHabits(
  List<OnboardingHabitDraft> drafts, {
  required CreateHabitUseCase create,
  required DeleteHabitUseCase delete,
  required SyncNotificationsUseCase sync,
  DateTime? now,
}) async {
  final created = <Habit>[];
  try {
    for (final draft in drafts) {
      final timestamp = now ?? DateTime.now();
      final habit = await create(
        title: draft.title,
        description: draft.description,
        color: draft.color,
        icon: draft.icon,
        startDate: timestamp,
        reminderEnabled: draft.reminderEnabled,
        reminderTime: draft.reminderTime,
        now: timestamp,
      );
      created.add(habit);
      await sync.onHabitSaved(habit);
    }
    return created;
  } catch (_) {
    await deleteOnboardingHabits(created, delete: delete, sync: sync);
    rethrow;
  }
}

/// Best-effort removal of onboarding habits and their reminders (rollback,
/// or the user backing out of the completion screen).
Future<void> deleteOnboardingHabits(
  List<Habit> habits, {
  required DeleteHabitUseCase delete,
  required SyncNotificationsUseCase sync,
}) async {
  for (final habit in habits) {
    try {
      await sync.onHabitDeleted(habit.id);
    } catch (_) {}
    try {
      await delete(habit.id);
    } catch (_) {}
  }
}
