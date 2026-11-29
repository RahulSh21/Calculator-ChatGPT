import 'dart:convert';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';

enum WrapPurpose { pin, password, recovery }

/// Version 1 fixes the Argon2id parameters and ciphertext format.
class MasterKeyWrap {
  new _(this.purpose, this._salt, this._nonce, this._ciphertext);

  factory decode(Map<String, Object?> json) {
    if (json case {
      'version': 1,
      'purpose': final String purpose,
      'salt': final String salt,
      'nonce': final String nonce,
      'ciphertext': final String ciphertext,
    }) {
      final kind = WrapPurpose.values.asNameMap()[purpose];
      if (kind != null &&
          salt.length == 24 &&
          nonce.length == 32 &&
          ciphertext.length == 64) {
        final saltBytes = base64Url.decode(salt);
        final nonceBytes = base64Url.decode(nonce);
        final ciphertextBytes = base64Url.decode(ciphertext);
        if (saltBytes.length == 16 &&
            nonceBytes.length == 24 &&
            ciphertextBytes.length == 48) {
          return MasterKeyWrap._(kind, saltBytes, nonceBytes, ciphertextBytes);
        }
      }
    }
    throw const FormatException('Unsupported master-key wrap');
  }

  final WrapPurpose purpose;
  final Uint8List _salt;
  final Uint8List _nonce;
  final Uint8List _ciphertext;

  Map<String, Object> encode() => {
    'version': 1,
    'purpose': purpose.name,
    'salt': base64Url.encode(_salt),
    'nonce': base64Url.encode(_nonce),
    'ciphertext': base64Url.encode(_ciphertext),
  };
}

/// Wraps a master key without exposing the wrapping keys to callers.
/// The caller owns returned [SecureKey] handles and disposes them on lock.
class MasterKeyCrypto {
  new(this._sodium);

  static const _operations = 3;
  static const int _memoryBytes = 64 * 1024 * 1024;
  static const _recoveryAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final RegExp _pin = RegExp(r'^[0-9]{4,8}$');
  static final RegExp _recovery = RegExp(r'^[A-HJ-NP-Z2-9]{24}$');

  final SodiumSumo _sodium;

  Aead get _cipher => _sodium.crypto.aeadXChaCha20Poly1305IETF;

  SecureKey generateMasterKey() => _cipher.keygen();

  String generateRecoveryKey() {
    final random = _sodium.randombytes.buf(24);
    try {
      return String.fromCharCodes(
        random.map((byte) => _recoveryAlphabet.codeUnitAt(byte & 31)),
      );
    } finally {
      random.fillRange(0, random.length, 0);
    }
  }

  MasterKeyWrap wrap({
    required SecureKey masterKey,
    required String accountId,
    required WrapPurpose purpose,
    required String credential,
  }) {
    if (masterKey.length != _cipher.keyBytes) {
      throw const FormatException('Invalid master key length');
    }
    final salt = _sodium.randombytes.buf(_sodium.crypto.pwhash.saltBytes);
    final nonce = _sodium.randombytes.buf(_cipher.nonceBytes);
    final associatedData = _context(accountId, purpose);
    final key = _derive(credential, purpose, salt);
    try {
      final ciphertext = masterKey.runUnlockedSync(
        (bytes) => _cipher.encrypt(
          message: bytes,
          nonce: nonce,
          key: key,
          additionalData: associatedData,
        ),
      );
      return MasterKeyWrap._(purpose, salt, nonce, ciphertext);
    } finally {
      key.dispose();
    }
  }

  SecureKey unwrap({
    required MasterKeyWrap envelope,
    required String accountId,
    required WrapPurpose expectedPurpose,
    required String credential,
  }) {
    if (envelope.purpose != expectedPurpose) {
      throw const FormatException('Master-key wrap purpose mismatch');
    }
    final associatedData = _context(accountId, expectedPurpose);
    final key = _derive(credential, expectedPurpose, envelope._salt);
    try {
      final plaintext = _cipher.decrypt(
        cipherText: envelope._ciphertext,
        nonce: envelope._nonce,
        key: key,
        additionalData: associatedData,
      );
      try {
        return _sodium.secureCopy(plaintext);
      } finally {
        plaintext.fillRange(0, plaintext.length, 0);
      }
    } finally {
      key.dispose();
    }
  }

  SecureKey _derive(String credential, WrapPurpose purpose, Uint8List salt) {
    final secret = purpose == WrapPurpose.recovery
        ? credential.replaceAll(RegExp(r'[\s-]'), '').toUpperCase()
        : credential;
    final valid = switch (purpose) {
      WrapPurpose.pin => _pin.hasMatch(secret),
      WrapPurpose.recovery => _recovery.hasMatch(secret),
      WrapPurpose.password => secret.isNotEmpty && secret.length <= 1024,
    };
    if (!valid) throw const FormatException('Invalid wrapping credential');
    return _sodium.crypto.pwhash.callStr(
      outLen: _cipher.keyBytes,
      password: secret,
      salt: salt,
      opsLimit: _operations,
      memLimit: _memoryBytes,
      alg: CryptoPwhashAlgorithm.argon2id13,
    );
  }

  Uint8List _context(String accountId, WrapPurpose purpose) {
    if (accountId.isEmpty || accountId.length > 128) {
      throw const FormatException('Invalid account ID');
    }
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode(['calculator.master-key', 1, accountId, purpose.name]),
      ),
    );
  }
}
