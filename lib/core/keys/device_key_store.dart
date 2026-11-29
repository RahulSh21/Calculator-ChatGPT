import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';

/// Platform-backed wrapping of a master key under a non-exportable device key.
/// Implementations bind the envelope to the account and authenticate access.
abstract interface class DeviceKeyStore {
  Future<Uint8List> wrap(String accountId, SecureKey masterKey);
  Future<SecureKey> unwrap(String accountId, Uint8List envelope);
  Future<void> delete(String accountId);
}
