import 'package:easy_localization/easy_localization.dart';
import 'package:starnyx/domain/entities/storage_stats.dart';

/// "4 thói quen · 812 sao · 46 ghi chép", with en plurals. Shared by Settings
/// and Backup so the two cannot drift apart.
String storageSummaryText(StorageStats? stats) => <String>[
  'settings.storage_habits_count'.plural(stats?.habitCount ?? 0),
  'settings.storage_checkins_count'.plural(stats?.completionCount ?? 0),
  'settings.storage_journal_count'.plural(stats?.journalCount ?? 0),
].join(' · ');
