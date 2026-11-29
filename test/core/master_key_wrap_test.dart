import 'dart:convert';
import 'dart:typed_data';

import 'package:calculator/core/crypto/master_key_wrap.dart';
import 'package:calculator/core/lock/pin_attempts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sodium/sodium_sumo.dart';

void main() {
  late MasterKeyCrypto crypto;
  late SecureKey masterKey;

  setUpAll(() async {
    crypto = MasterKeyCrypto(await SodiumSumoInit.init());
  });

  setUp(() {
    masterKey = crypto.generateMasterKey();
    addTearDown(masterKey.dispose);
  });

  test('independent credentials unwrap the same 256-bit master key', () {
    final recovery = crypto.generateRecoveryKey();
    expect(recovery, matches(r'^[A-HJ-NP-Z2-9]{24}$'));
    final displayRecovery = [
      recovery.substring(0, 8),
      recovery.substring(8).toLowerCase(),
    ].join('-');
    final credentials = {
      WrapPurpose.pin: '123456',
      WrapPurpose.password: 'test password',
      WrapPurpose.recovery: recovery,
    };
    final salts = <Object>{};
    final nonces = <Object>{};
    for (final entry in credentials.entries) {
      final envelope = crypto.wrap(
        masterKey: masterKey,
        accountId: 'account-a',
        purpose: entry.key,
        credential: entry.value,
      );
      final json = envelope.encode();
      expect(salts.add(json['salt']!), isTrue);
      expect(nonces.add(json['nonce']!), isTrue);
      final decoded = MasterKeyWrap.decode(json);
      final key = crypto.unwrap(
        envelope: decoded,
        accountId: 'account-a',
        expectedPurpose: entry.key,
        credential: entry.key == WrapPurpose.recovery
            ? displayRecovery
            : entry.value,
      );
      try {
        expect(key, equals(masterKey));
        expect(key.length, 32);
      } finally {
        key.dispose();
      }
    }
  });

  test('rejects wrong credentials, account, purpose and tampering', () {
    final envelope = crypto.wrap(
      masterKey: masterKey,
      accountId: 'account-a',
      purpose: WrapPurpose.pin,
      credential: '123456',
    );
    SecureKey unwrap(MasterKeyWrap input, String account, String pin) =>
        crypto.unwrap(
          envelope: input,
          accountId: account,
          expectedPurpose: WrapPurpose.pin,
          credential: pin,
        );
    expect(() => unwrap(envelope, 'account-a', '123457'), throwsException);
    expect(() => unwrap(envelope, 'account-b', '123456'), throwsException);
    final encoded = envelope.encode();
    final bytes = Uint8List.fromList(
      base64Url.decode(encoded['ciphertext']! as String),
    );
    bytes[0] ^= 1;
    expect(
      () => unwrap(
        MasterKeyWrap.decode({
          ...encoded,
          'ciphertext': base64Url.encode(bytes),
        }),
        'account-a',
        '123456',
      ),
      throwsException,
    );
    expect(
      () => unwrap(
        MasterKeyWrap.decode({...encoded, 'purpose': 'password'}),
        'account-a',
        '123456',
      ),
      throwsFormatException,
    );
    expect(
      () => MasterKeyWrap.decode({...encoded, 'version': 2}),
      throwsFormatException,
    );
    expect(
      () => MasterKeyWrap.decode({...encoded, 'nonce': 'bad'}),
      throwsFormatException,
    );
  });

  test('PIN delay escalates and caps at one hour', () {
    var now = DateTime.utc(2026, 11, 30);
    var attempts = const PinAttempts();
    for (var i = 0; i < 4; i++) {
      attempts = attempts.failureAt(now);
      expect(attempts.isLockedAt(now), isFalse);
    }
    const delays = [
      Duration(seconds: 30),
      Duration(minutes: 1),
      Duration(minutes: 5),
      Duration(minutes: 15),
      Duration(hours: 1),
      Duration(hours: 1),
    ];
    for (final delay in delays) {
      attempts = attempts.failureAt(now);
      expect(attempts.lockedUntil, now.add(delay));
      expect(attempts.failureAt(now), same(attempts));
      now = now.add(delay);
      expect(attempts.isLockedAt(now), isFalse);
    }
  });
}
