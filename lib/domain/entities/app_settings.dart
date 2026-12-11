import 'package:equatable/equatable.dart';

const Object _unset = Object();

// Domain object for app-wide settings that are not tied to one screen.
class AppSettings extends Equatable {
  const AppSettings({
    required this.lastSelectedHabitId,
    required this.updatedAt,
  });

  final String? lastSelectedHabitId;
  final DateTime updatedAt;

  // This keeps selection restore logic easy to read in use cases.
  bool get hasSelectedHabit => lastSelectedHabitId != null;

  // Copy helpers keep settings updates immutable.
  AppSettings copyWith({
    Object? lastSelectedHabitId = _unset,
    DateTime? updatedAt,
  }) {
    return AppSettings(
      lastSelectedHabitId: identical(lastSelectedHabitId, _unset)
          ? this.lastSelectedHabitId
          : lastSelectedHabitId as String?,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[lastSelectedHabitId, updatedAt];
}
