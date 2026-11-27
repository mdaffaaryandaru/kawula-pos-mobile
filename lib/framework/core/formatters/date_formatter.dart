class DateFormatter {
  static String formatTime(
    DateTime value, {
    String separator = ':',
    bool includeSeconds = false,
  }) => formatTimeParts(
    value.hour,
    value.minute,
    second: includeSeconds ? value.second : null,
    separator: separator,
  );

  static String formatTimeParts(
    int hour,
    int minute, {
    int? second,
    String separator = ':',
  }) {
    final time = '${_twoDigits(hour)}$separator${_twoDigits(minute)}';
    return second == null ? time : '$time$separator${_twoDigits(second)}';
  }

  static String formatDate(
    DateTime value, {
    String separator = '/',
    bool yearFirst = false,
    bool padComponents = true,
    bool padYear = false,
  }) {
    final day = padComponents ? _twoDigits(value.day) : '${value.day}';
    final month = padComponents ? _twoDigits(value.month) : '${value.month}';
    final year = value.year.toString();
    final formattedYear = padYear || yearFirst ? year.padLeft(4, '0') : year;
    return yearFirst
        ? '$formattedYear$separator$month$separator$day'
        : '$day$separator$month$separator$formattedYear';
  }

  static String formatDateTime(
    DateTime value, {
    String dateSeparator = '/',
    String dateTimeSeparator = ' ',
    String timeSeparator = ':',
    bool includeSeconds = false,
    bool yearFirst = false,
    bool padDateComponents = true,
    bool padYear = false,
  }) =>
      '${formatDate(
        value,
        separator: dateSeparator,
        yearFirst: yearFirst,
        padComponents: padDateComponents,
        padYear: padYear,
      )}$dateTimeSeparator'
      '${formatTime(value, separator: timeSeparator, includeSeconds: includeSeconds)}';

  static String formatCompactDate(DateTime value) =>
      '${value.year}${_twoDigits(value.month)}${_twoDigits(value.day)}';

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
