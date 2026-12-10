import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/habit_symbols.dart';

void main() {
  test('star is the fallback key for unknown keys', () {
    expect(HabitSymbols.defaultKey, 'star');
    expect(HabitSymbols.iconFor(null), HabitSymbols.icons['star']);
    expect(HabitSymbols.iconFor('unknown-key'), HabitSymbols.icons['star']);
    expect(HabitSymbols.iconFor(''), HabitSymbols.icons['star']);
  });

  test('new habits start on aries', () {
    expect(HabitSymbols.newHabitKey, 'aries');
    expect(HabitSymbols.zodiac.first, HabitSymbols.newHabitKey);
  });

  test('the 12 zodiac keys resolve, in order, to Hugeicons zodiac glyphs', () {
    expect(HabitSymbols.zodiac, <String>[
      'aries',
      'taurus',
      'gemini',
      'cancer',
      'leo',
      'virgo',
      'libra',
      'scorpio',
      'sagittarius',
      'capricorn',
      'aquarius',
      'pisces',
    ]);
    for (final key in HabitSymbols.zodiac) {
      expect(HabitSymbols.isZodiac(key), isTrue);
      expect(HabitSymbols.icons[key], isNotNull, reason: key);
    }
    expect(
      HabitSymbols.iconFor('scorpio'),
      HugeIconsStrokeRounded.strokeRoundedZodiacScorpio,
    );
  });

  test('legacy keys still resolve (persisted data contract)', () {
    const legacy = <String>[
      'star', 'clover', 'sprout', 'leaf', 'flower', 'tree', 'heart', //
      'brain', 'music', 'pencil', 'flame', 'zap', 'dumbbell', 'bike', //
      'run', 'moon', 'sun', 'cloud', 'coffee', 'book', 'home', 'droplet',
    ];
    for (final key in legacy) {
      expect(HabitSymbols.icons[key], isNotNull, reason: key);
      expect(HabitSymbols.isZodiac(key), isFalse);
    }
    expect(HabitSymbols.icons.length, legacy.length + 12);
  });

  test('every icon is a non-empty list of glyph elements', () {
    for (final entry in HabitSymbols.icons.entries) {
      expect(entry.value, isNotEmpty, reason: 'empty icon for "${entry.key}"');
      for (final element in entry.value) {
        expect(element, isA<List<dynamic>>());
        expect(element.length, 2);
      }
    }
  });
}
