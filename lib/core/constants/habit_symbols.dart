import 'package:hugeicons/styles/stroke_rounded.dart';

// Habit symbol catalog. Keys are a persisted data contract (DB + backups):
// never rename, remove or reuse a key. The picker shows the 12 zodiac signs
// ([zodiac]); the 22 legacy keys stay so existing habits and old backups keep
// rendering. `star` is the fallback for unknown keys; new habits start on
// [newHabitKey].
abstract final class HabitSymbols {
  static const String defaultKey = 'star';
  static const String newHabitKey = 'aries';

  /// Zodiac order; localized as `starnyx_form.zodiac.<key>`.
  static const List<String> zodiac = <String>[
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
  ];

  static bool isZodiac(String? key) => zodiac.contains(key);

  static const Map<String, List<List<dynamic>>> icons =
      <String, List<List<dynamic>>>{
        'star': HugeIconsStrokeRounded.strokeRoundedStar,
        'clover': HugeIconsStrokeRounded.strokeRoundedClover,
        'sprout': HugeIconsStrokeRounded.strokeRoundedSprout,
        'leaf': HugeIconsStrokeRounded.strokeRoundedLeaf01,
        'flower': HugeIconsStrokeRounded.strokeRoundedFlower01,
        'tree': HugeIconsStrokeRounded.strokeRoundedTree01,
        'heart': HugeIconsStrokeRounded.strokeRoundedHeart,
        'brain': HugeIconsStrokeRounded.strokeRoundedBrain,
        'music': HugeIconsStrokeRounded.strokeRoundedMusic,
        'pencil': HugeIconsStrokeRounded.strokeRoundedPencil,
        'flame': HugeIconsStrokeRounded.strokeRoundedFlame,
        'zap': HugeIconsStrokeRounded.strokeRoundedZap,
        'dumbbell': HugeIconsStrokeRounded.strokeRoundedDumbbell01,
        'bike': HugeIconsStrokeRounded.strokeRoundedBike,
        'run': HugeIconsStrokeRounded.strokeRoundedRunningShoes,
        'moon': HugeIconsStrokeRounded.strokeRoundedMoon01,
        'sun': HugeIconsStrokeRounded.strokeRoundedSun01,
        'cloud': HugeIconsStrokeRounded.strokeRoundedCloud,
        'coffee': HugeIconsStrokeRounded.strokeRoundedCoffee01,
        'book': HugeIconsStrokeRounded.strokeRoundedBookOpen01,
        'home': HugeIconsStrokeRounded.strokeRoundedHome01,
        'droplet': HugeIconsStrokeRounded.strokeRoundedDroplet,
        'aries': HugeIconsStrokeRounded.strokeRoundedZodiacAries,
        'taurus': HugeIconsStrokeRounded.strokeRoundedZodiacTaurus,
        'gemini': HugeIconsStrokeRounded.strokeRoundedZodiacGemini,
        'cancer': HugeIconsStrokeRounded.strokeRoundedZodiacCancer,
        'leo': HugeIconsStrokeRounded.strokeRoundedZodiacLeo,
        'virgo': HugeIconsStrokeRounded.strokeRoundedZodiacVirgo,
        'libra': HugeIconsStrokeRounded.strokeRoundedZodiacLibra,
        'scorpio': HugeIconsStrokeRounded.strokeRoundedZodiacScorpio,
        'sagittarius': HugeIconsStrokeRounded.strokeRoundedZodiacSagittarius,
        'capricorn': HugeIconsStrokeRounded.strokeRoundedZodiacCapricorn,
        'aquarius': HugeIconsStrokeRounded.strokeRoundedZodiacAquarius,
        'pisces': HugeIconsStrokeRounded.strokeRoundedZodiacPisces,
      };

  // Unknown keys fall back to `star` so a bad backup or a stale DB row never
  // crashes the UI.
  static List<List<dynamic>> iconFor(String? key) {
    return icons[key] ?? icons[defaultKey]!;
  }
}
