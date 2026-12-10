// 21 x 18 rows = 378 cells, enough for 365 and 366 days.
const int homeGridColumnCount = 21;

int homeGridDayCountForYear(int year) {
  return DateTime.utc(
    year + 1,
    1,
    1,
  ).difference(DateTime.utc(year, 1, 1)).inDays;
}

DateTime homeGridDateForIndex(int year, int index) {
  return DateTime.utc(year, 1, 1).add(Duration(days: index));
}
