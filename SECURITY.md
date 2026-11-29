# Security

Report suspected vulnerabilities through GitHub private vulnerability reporting when available. Keep credentials, personal data, recovery material and reproduction artifacts out of public issues.

The M0 app has no account, backend connection or vault. The vault threat model and security review are tracked in the [roadmap](docs/MILESTONES.md).

## Vault key management under development

M4 introduces versioned wraps for a random 256-bit master key. PIN, account password and Recovery Key each use an independently salted Argon2id derivation. XChaCha20-Poly1305 authenticates the ciphertext, account ID, wrap purpose and version. Version 1 fixes Argon2id at three operations and 64 MiB so untrusted envelope metadata cannot set unbounded KDF costs.

The device wrap has a separate platform interface. Its implementation must protect the device key with Android Keystore or the iOS Secure Enclave. PIN and device wraps are intended for local storage only. Account and Recovery Key wraps are the only wraps intended for upload.

The security design assumes a trusted OS while the vault is unlocked. A low-entropy PIN is vulnerable to offline guessing if an attacker extracts the PIN envelope. The attempt delay can limit UI guessing once the app persists and enforces the policy. An attacker with the envelope can run the KDF independently. Limit key exposure using platform storage, dispose of unwrapped keys on lock, and complete the external design review before payment flows.

Account verification, device key storage, secure UI transitions and lifecycle-triggered locking require end-to-end verification before enabling the vault.
