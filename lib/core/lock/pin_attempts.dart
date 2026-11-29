/// Shared policy for the PIN unlock UI and its persistent attempt store.
class PinAttempts {
  const new({this.failures = 0, this.lockedUntil});

  static const _delays = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  final int failures;
  final DateTime? lockedUntil;

  bool isLockedAt(DateTime now) => lockedUntil?.isAfter(now) ?? false;

  PinAttempts failureAt(DateTime now) {
    if (isLockedAt(now)) return this;
    final count = (failures + 1).clamp(1, 9);
    final deadline = count < 5 ? null : now.add(_delays[count - 5]);
    return PinAttempts(failures: count, lockedUntil: deadline);
  }
}
