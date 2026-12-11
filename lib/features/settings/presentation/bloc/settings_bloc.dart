import 'dart:io';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:starnyx/core/constants/enums.dart';
import 'package:starnyx/core/services/core_services.dart';
import 'package:starnyx/core/utils/backup_file_codec.dart';
import 'package:starnyx/domain/entities/storage_stats.dart';
import 'package:starnyx/domain/usecases/delete_all_data_use_case.dart';
import 'package:starnyx/domain/usecases/export_data_use_case.dart';
import 'package:starnyx/domain/usecases/import_data_use_case.dart';
import 'package:starnyx/domain/usecases/load_active_starnyx_use_case.dart';
import 'package:starnyx/domain/usecases/load_starnyx_completion_dates_for_year_use_case.dart';
import 'package:starnyx/domain/usecases/load_starnyx_progress_stats_use_case.dart';
import 'package:starnyx/domain/usecases/load_starnyxs_use_case.dart';
import 'package:starnyx/domain/usecases/set_all_reminders_enabled_use_case.dart';
import 'package:starnyx/domain/usecases/sync_notifications_use_case.dart';

import 'settings_event.dart';
import 'settings_state.dart';

typedef TempDirectoryProvider = Future<Directory> Function();
typedef NowProvider = DateTime Function();
typedef StorageStatsLoader = Future<StorageStats> Function();

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({
    required ExportDataUseCase exportDataUseCase,
    required ImportDataUseCase importDataUseCase,
    required SyncNotificationsUseCase syncNotificationsUseCase,
    required LoadStarnyxsUseCase loadStarnyxsUseCase,
    required LoadActiveStarNyxUseCase loadActiveStarNyxUseCase,
    required LoadStarNyxProgressStatsUseCase loadStarNyxProgressStatsUseCase,
    required SetAllRemindersEnabledUseCase setAllRemindersEnabledUseCase,
    required DeleteAllDataUseCase deleteAllDataUseCase,
    required StorageStatsLoader loadStorageStats,
    LoadStarNyxCompletionDatesForYearUseCase? loadCompletionDatesForYearUseCase,
    Future<bool> Function()? hasNotificationPermission,
    BackupFileCodec? backupFileCodec,
    TempDirectoryProvider? tempDirectoryProvider,
    NowProvider? nowProvider,
    AppLogService logger = const NoOpAppLogService(),
  }) : _exportDataUseCase = exportDataUseCase,
       _importDataUseCase = importDataUseCase,
       _syncNotificationsUseCase = syncNotificationsUseCase,
       _loadStarnyxsUseCase = loadStarnyxsUseCase,
       _loadActiveStarNyxUseCase = loadActiveStarNyxUseCase,
       _loadStarNyxProgressStatsUseCase = loadStarNyxProgressStatsUseCase,
       _setAllRemindersEnabledUseCase = setAllRemindersEnabledUseCase,
       _deleteAllDataUseCase = deleteAllDataUseCase,
       _loadStorageStats = loadStorageStats,
       _loadCompletionDatesForYearUseCase = loadCompletionDatesForYearUseCase,
       _hasNotificationPermission = hasNotificationPermission,
       _backupFileCodec = backupFileCodec ?? BackupFileCodec(),
       _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _nowProvider = nowProvider ?? DateTime.now,
       _logger = logger,
       super(const SettingsState()) {
    on<SettingsExportRequested>(_onExportRequested);
    on<SettingsImportRequested>(_onImportRequested);
    on<SettingsSummaryRequested>(_onSummaryRequested);
    on<SettingsRemindersToggled>(_onRemindersToggled);
    on<SettingsStorageRequested>(_onStorageRequested);
    on<SettingsDeleteAllRequested>(_onDeleteAllRequested);
  }

  final ExportDataUseCase _exportDataUseCase;
  final ImportDataUseCase _importDataUseCase;
  final SyncNotificationsUseCase _syncNotificationsUseCase;
  final LoadStarnyxsUseCase _loadStarnyxsUseCase;
  final LoadActiveStarNyxUseCase _loadActiveStarNyxUseCase;
  final LoadStarNyxProgressStatsUseCase _loadStarNyxProgressStatsUseCase;
  final SetAllRemindersEnabledUseCase _setAllRemindersEnabledUseCase;
  final DeleteAllDataUseCase _deleteAllDataUseCase;
  final StorageStatsLoader _loadStorageStats;
  final LoadStarNyxCompletionDatesForYearUseCase?
  _loadCompletionDatesForYearUseCase;
  final Future<bool> Function()? _hasNotificationPermission;
  final BackupFileCodec _backupFileCodec;
  final TempDirectoryProvider _tempDirectoryProvider;
  final NowProvider _nowProvider;
  final AppLogService _logger;

  Future<void> _onSummaryRequested(
    SettingsSummaryRequested event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _emitSummary(emit);
    } catch (error, stackTrace) {
      // Summary is decorative; keep the last known values on failure.
      _logger.error(
        'SettingsBloc',
        'summary failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _onRemindersToggled(
    SettingsRemindersToggled event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _setAllRemindersEnabledUseCase(event.enabled);
      await _emitSummary(emit);
    } catch (error, stackTrace) {
      _logger.error(
        'SettingsBloc',
        'reminders toggle failed enabled=${event.enabled}',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          remindersToggleFailureCount: state.remindersToggleFailureCount + 1,
        ),
      );
      // Show what actually got saved.
      try {
        await _emitSummary(emit);
      } catch (_) {}
    }
  }

  Future<void> _onStorageRequested(
    SettingsStorageRequested event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      emit(state.copyWith(storage: await _loadStorageStats()));
    } catch (error, stackTrace) {
      _logger.error(
        'SettingsBloc',
        'storage stats failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _onDeleteAllRequested(
    SettingsDeleteAllRequested event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(deleteAllStatus: AsyncStatus.inProgress));
    try {
      await _deleteAllDataUseCase();
      emit(
        state.copyWith(
          deleteAllStatus: AsyncStatus.success,
          storage: await _loadStorageStats(),
        ),
      );
      await _emitSummary(emit);
    } catch (error, stackTrace) {
      _logger.error(
        'SettingsBloc',
        'delete all failed',
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(deleteAllStatus: AsyncStatus.failure));
    }
  }

  Future<void> _emitSummary(Emitter<SettingsState> emit) async {
    final now = _nowProvider();
    final starnyxs = await _loadStarnyxsUseCase();
    final active = await _loadActiveStarNyxUseCase(now: now);
    final streak = active == null
        ? 0
        : (await _loadStarNyxProgressStatsUseCase(
            starnyxId: active.id,
            year: now.year,
            today: now,
          )).currentStreak;
    final recentLit = active == null
        ? const <bool>[]
        : await _loadRecentLit(active.id, now);
    var notificationsAllowed = state.notificationsAllowed;
    try {
      notificationsAllowed =
          await _hasNotificationPermission?.call() ?? notificationsAllowed;
    } catch (_) {}
    emit(
      state.copyWith(
        starnyxs: starnyxs,
        activeHabitTitle: active?.title,
        activeHabit: active,
        recentLit: recentLit,
        currentStreak: streak,
        notificationsAllowed: notificationsAllowed,
      ),
    );
  }

  // Last 7 days (oldest first), for the language sheet preview only: a
  // failure here must not break the summary.
  Future<List<bool>> _loadRecentLit(String starnyxId, DateTime now) async {
    final load = _loadCompletionDatesForYearUseCase;
    if (load == null) return const <bool>[];
    try {
      final days = <DateTime>[
        for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
      ];
      final lit = <DateTime>{};
      for (final year in <int>{for (final d in days) d.year}) {
        lit.addAll(await load(starnyxId: starnyxId, year: year));
      }
      return <bool>[for (final d in days) lit.contains(d)];
    } catch (_) {
      return const <bool>[];
    }
  }

  Future<void> _onExportRequested(
    SettingsExportRequested event,
    Emitter<SettingsState> emit,
  ) async {
    _logger.debug('SettingsBloc', 'export begin');
    emit(
      state.copyWith(
        exportStatus: AsyncStatus.inProgress,
        importStatus: AsyncStatus.idle,
      ),
    );
    try {
      final jsonText = await _exportDataUseCase();
      final backupText = await _backupFileCodec.encodeJson(
        jsonText,
        passphrase: event.passphrase,
      );
      final tempDir = await _tempDirectoryProvider();
      await deleteStaleBackupExports(tempDir, logger: _logger);
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(_nowProvider());
      final file = File(
        '${tempDir.path}/$backupExportFilePrefix$timestamp.$backupFileExtension',
      );
      await file.writeAsString(backupText);
      _logger.debug(
        'SettingsBloc',
        'export success path=${file.path} bytes=${backupText.length}',
      );
      emit(
        state.copyWith(
          exportStatus: AsyncStatus.success,
          exportedFilePath: file.path,
        ),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'SettingsBloc',
        'export failed',
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(exportStatus: AsyncStatus.failure));
    }
  }

  Future<void> _onImportRequested(
    SettingsImportRequested event,
    Emitter<SettingsState> emit,
  ) async {
    _logger.debug(
      'SettingsBloc',
      'import begin keys=${event.jsonPayload.keys.join(',')}',
    );
    emit(
      state.copyWith(
        importStatus: AsyncStatus.inProgress,
        exportStatus: AsyncStatus.idle,
      ),
    );
    try {
      await _importDataUseCase(event.jsonPayload);
      await _syncNotificationsUseCase.rebuildAllFromLocalData();
      // Fresh habits ride along with success so the backup screen knows
      // whether the imported data needs notification permission.
      final starnyxs = await _loadStarnyxsUseCase();
      _logger.debug('SettingsBloc', 'import success');
      emit(
        state.copyWith(importStatus: AsyncStatus.success, starnyxs: starnyxs),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'SettingsBloc',
        'import failed',
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(importStatus: AsyncStatus.failure));
    }
  }
}
