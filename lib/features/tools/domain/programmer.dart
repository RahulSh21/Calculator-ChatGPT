enum BitOperation { and, or, xor, not, shiftLeft, shiftRight }

BigInt parseInteger(String source, int base) {
  final text = source.trim();
  final value = text.length > 4096 ? null : BigInt.tryParse(text, radix: base);
  if (value == null) {
    throw const FormatException('Invalid integer in this base');
  }
  return value;
}

BigInt bitwise(BitOperation operation, BigInt a, BigInt b) {
  if (operation == BitOperation.shiftLeft ||
      operation == BitOperation.shiftRight) {
    if (b.isNegative || b > BigInt.from(4096)) {
      throw const FormatException('Shift count must be between 0 and 4096');
    }
  }
  return switch (operation) {
    BitOperation.and => a & b,
    BitOperation.or => a | b,
    BitOperation.xor => a ^ b,
    BitOperation.not => ~a,
    BitOperation.shiftLeft => a << b.toInt(),
    BitOperation.shiftRight => a >> b.toInt(),
  };
}
