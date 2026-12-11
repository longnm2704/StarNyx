import 'dart:math';

import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/utils/date_utils.dart' as core_date;
import 'package:starnyx/domain/entities/domain_entities.dart';
import 'package:starnyx/domain/repositories/domain_repositories.dart';
import 'package:starnyx/domain/usecases/sync_notifications_use_case.dart';

/// Debug-only demo data for testing the whole app by hand (Settings → test
/// button, shown in debug builds only). Re-running replaces the previous demo
/// data (fixed `demo-*` ids); the user's own habits are left alone.
Future<void> seedDemoData() async {
  final starnyxs = serviceLocator<StarNyxRepository>();
  final completions = serviceLocator<CompletionRepository>();
  final journal = serviceLocator<JournalEntryRepository>();
  final settings = serviceLocator<AppSettingsRepository>();

  final now = DateTime.now();
  final today = core_date.DateUtils.nowDate();
  final random = Random(42);

  // (title, symbol, color, days since start, lit rate, reminder, description)
  const habits = <(String, String, String, int, double, String?, String?)>[
    (
      'Thiền 10 phút',
      'pisces',
      '#F4C46A',
      340,
      0.85,
      '07:00',
      'Mười phút yên tĩnh mỗi sáng',
    ),
    ('Đọc sách 20 phút', 'gemini', '#B49CFF', 300, 0.7, '21:30', null),
    ('Uống đủ 2 lít nước', 'aquarius', '#6FD3E8', 200, 0.6, null, null),
    (
      'Chạy bộ buổi tối quanh hồ cùng bạn bè',
      'leo',
      '#FF8FA3',
      120,
      0.4,
      '18:00',
      'Tên dài để kiểm tra cắt chữ',
    ),
    ('Học tiếng Nhật', 'capricorn', '#B49CFF', 60, 0.55, null, null),
    (
      'Ngủ trước 23h',
      'heart',
      '#F4C46A',
      30,
      0.3,
      null,
      'Biểu tượng cũ (không phải cung)',
    ),
    ('Không đường', 'virgo', '#6FD3E8', 3, 1, null, 'Vừa bắt đầu'),
  ];

  for (var i = 0; i < habits.length; i++) {
    final (title, icon, color, age, rate, reminder, description) = habits[i];
    final id = 'demo-$i';
    final start = today.subtract(Duration(days: age));

    await journal.deleteJournalEntriesForStarnyx(id);
    await completions.deleteCompletionsForStarnyx(id);
    await starnyxs.saveStarnyx(
      StarNyx(
        id: id,
        title: title,
        description: description,
        color: color,
        startDate: start,
        reminderEnabled: reminder != null,
        reminderTime: reminder,
        createdAt: start,
        updatedAt: now,
        displayOrder: i,
        icon: icon,
      ),
    );

    // Streaky pattern: runs of lit days broken by misses. Today is left
    // unlit on the first habit so "Thắp hôm nay" can be tried.
    var lit = true;
    for (var d = 0; d <= age; d++) {
      if (d == 0 && i == 0) continue;
      if (random.nextDouble() > (lit ? rate : rate * 0.5)) {
        lit = !lit;
      }
      if (!lit) continue;
      await completions.saveCompletion(
        Completion(
          starnyxId: id,
          date: today.subtract(Duration(days: d)),
          completed: true,
        ),
      );
    }
  }

  const notes = <String>[
    'Hôm nay dậy sớm, ngồi thiền mười phút. Đầu óc nhẹ hơn hẳn.',
    'Đọc được ba chương. Nhân vật chính cuối cùng cũng quyết định rời đi.',
    'Ngày mệt nhưng vẫn giữ được thói quen. Chỉ cần thắp một ngôi sao nhỏ.',
    'Trời mưa nên chạy trong nhà. Không vui bằng ra hồ nhưng vẫn ổn.',
    'Học được 20 chữ kanji mới. 日本語は難しいけど楽しい。',
    'Một ghi chép rất dài để kiểm tra giao diện khi nội dung nhiều dòng. '
        'Hôm nay có nhiều việc: họp từ sáng, chiều sửa lỗi, tối mới có thời '
        'gian cho bản thân. Dù vậy mình vẫn giữ được nhịp, và điều đó làm '
        'mình thấy tự hào hơn bất kỳ kết quả nào khác trong ngày.',
    'Quên mất hôm qua. Hôm nay bắt đầu lại.',
  ];
  const tags = <List<String>>[
    <String>['buổi sáng', 'bình an'],
    <String>['sách'],
    <String>[],
    <String>['chạy bộ', 'mưa'],
    <String>['tiếng Nhật', 'kanji'],
    <String>['bận rộn'],
    <String>[],
  ];
  for (var n = 0; n < 24; n++) {
    final habit = n % 5;
    final daysAgo = n * 3 + (n % 2);
    await journal.saveJournalEntry(
      JournalEntry(
        id: 0,
        starnyxId: 'demo-$habit',
        date: today.subtract(Duration(days: daysAgo)),
        content: notes[n % notes.length],
        createdAt: now.subtract(Duration(days: daysAgo, hours: n % 7)),
        mood: JournalMood.values[n % JournalMood.values.length],
        energy: n % 3 == 0 ? null : 1 + n % 5,
        sleepMinutes: n % 4 == 0 ? 360 + (n * 17) % 180 : null,
        tags: tags[n % tags.length],
      ),
    );
  }

  await settings.saveAppSettings(
    AppSettings(lastSelectedStarnyxId: 'demo-0', updatedAt: now),
  );
  await serviceLocator<SyncNotificationsUseCase>().rebuildAllFromLocalData();
}
