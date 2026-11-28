enum DigitGrouping { international, indian }

String groupDecimal(String decimal, DigitGrouping grouping) {
  final parts = decimal.split('.');
  final negative = parts.first.startsWith('-');
  final whole = negative ? parts.first.substring(1) : parts.first;
  final groups = <String>[];
  var end = whole.length;
  var size = 3;
  while (end > size) {
    groups.add(whole.substring(end - size, end));
    end -= size;
    if (grouping == DigitGrouping.indian) size = 2;
  }
  groups.add(whole.substring(0, end));
  return '${negative ? '-' : ''}${groups.reversed.join(',')}'
      '${parts.length == 2 ? '.${parts.last}' : ''}';
}
