typedef CalendarAge = ({int years, int months, int days});

DateTime dateOnly(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

int daysBetween(DateTime start, DateTime end) =>
    dateOnly(end).difference(dateOnly(start)).inDays;

DateTime addDays(DateTime date, int days) =>
    dateOnly(date).add(Duration(days: days));

DateTime _addMonths(DateTime date, int months) {
  final next = DateTime.utc(date.year, date.month + months);
  final lastDay = DateTime.utc(next.year, next.month + 1, 0).day;
  return DateTime.utc(next.year, next.month, date.day.clamp(1, lastDay));
}

CalendarAge ageBetween(DateTime birth, DateTime asOf) {
  final start = dateOnly(birth);
  final end = dateOnly(asOf);
  if (end.isBefore(start)) {
    throw const FormatException('Birth date is after end date');
  }
  var months = (end.year - start.year) * 12 + end.month - start.month;
  if (_addMonths(start, months).isAfter(end)) months--;
  return (
    years: months ~/ 12,
    months: months % 12,
    days: daysBetween(_addMonths(start, months), end),
  );
}

double bodyMassIndex(double kilograms, double metres) {
  if (!kilograms.isFinite ||
      !metres.isFinite ||
      kilograms <= 0 ||
      metres <= 0) {
    throw const FormatException('Invalid height or weight');
  }
  return kilograms / (metres * metres);
}

double percentChange(double from, double to) {
  if (from == 0) throw const FormatException('Starting value is zero');
  return (to - from) / from.abs() * 100;
}
