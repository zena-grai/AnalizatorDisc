# Update signing setup

The updater must trust a public key embedded in the installed application. A checksum downloaded beside the payload is not an authenticity check.

## One-time key setup

1. On a trusted Windows machine, run `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\New-UpdateSigningKey.ps1`.
2. Store the complete contents of `AnalizatorDisc.private.xml` as a GitHub Actions repository secret named `RSA_PRIVATE_KEY_XML` (Settings → Secrets and variables → Actions).
3. Keep an offline encrypted backup of the private key. Never commit it, upload it to an issue, or paste it into chat.
4. Provide only the contents of `AnalizatorDisc.public.xml` for embedding into the application source. The public key is not secret.
5. Delete the unencrypted local private-key file after securely backing it up.

## Publishing

After the public key has been embedded in the updater, create and push a version tag matching the app version, for example `v1.3.6`. The `Signed release` workflow validates the source, signs the exact BAT bytes using RSA/SHA-256, and publishes both `DiskAnalyzer.bat` and its detached `.sig` file as GitHub Release assets.

The updater must verify the signature against the embedded public key before parsing or installing the downloaded payload. It must fail closed if the signature is absent, malformed, or invalid.

## Security notes

- The private key is used only by the release workflow and is not included in the repository or release.
- The signature authenticates the exact bytes of the update, not merely its version string.
- A GitHub account or workflow compromise alone should not be enough to forge a release without the private signing key. Protect the account with MFA and restrict who can modify release workflows.
- A compromised signing key can sign malicious updates. Revoke/rotate it by shipping a new application version with a new pinned public key.
