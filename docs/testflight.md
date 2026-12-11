# Little Paws TestFlight

The app target/scheme is `LittlePaws`, display name **Little Paws**, bundle ID
`uk.co.kylescudder.littlepaws`, minimum iOS 18, landscape iPhone and iPad. There
are no extensions, purchases, remote services, tracking or account features.

## One-time Apple and GitHub setup

1. Register the explicit bundle identifier in the correct paid Apple Developer
   team. Create its iOS App Store Connect record (SKU `little-paws` is suitable).
   Confirm the chosen display name is available; only Apple can establish that.
2. Use an App Store Connect team API key with upload access. Its key ID,
   issuer UUID and P8 populate the three matching Actions secrets in README.
3. Export an Apple Distribution certificate **with its private key** to a
   password-protected P12. Reuse the house distribution certificate if its
   private key is available. Never revoke a certificate used by another app.
4. Create an **App Store Connect** distribution profile named exactly
   **LittlePaws App Store** for this bundle ID and that certificate. Development,
   ad hoc, enterprise, expired or different-app profiles fail CI preflight.
5. Set the eight Actions secrets listed in README. Encode the P12 and profile
   as single-line base64. The raw P8 secret retains its actual line breaks.
   Prefer a private secret input or `gh secret set --body-file`; never paste
   credentials into a chat, issue, PR description or command-line literal.
6. Run **iOS · Build**. Then run **iOS · TestFlight** on `main` with
   `verify_delivery_id` empty. The runner label matches the house apps.
7. Confirm the processed build in App Store Connect, complete beta information
   and select internal TestFlight groups. Add the build to the intended group;
   automatic distribution depends on that group's App Store Connect settings.
   External testing requires beta review. This pipeline does not submit to the
   public App Store or silently add testers.

## What each release proves

The workflow verifies checksums and signing regression checks, runs the actual
simulator suite, then installs signing material into a temporary keychain.
Decoded profiles must match the export mapping, team, platform and a currently
valid certificate/private-key identity. They must be unexpired App Store
distribution profiles. No secrets are included in evidence artifacts.

The archive is built with the CI team and `<run number>.<run attempt>` version.
The app hook checks bundle/display name, version, landscape on both device
families, app icon, export compliance, and absence of backend/analytics values.
That exact archive is exported using `Scripts/ci/ExportOptions.plist` and
uploaded using the house App Store Connect API credentials. `--wait` makes
Apple processing part of the job, rather than treating transfer as completion.

The workflow summary names the source SHA and build number. Actions artifacts
contain the XCTest result bundle and upload JSON (seven-day retention). The
temporary keychain, P8 and provisioned profiles are removed during cleanup.

## Recovery

- **Missing credentials:** CI reports missing secret names before building.
  GitHub can list secret names but cannot reveal values from another repo.
  Supply the original values through a secure input or the repository settings.
- **Wrong/expired profile or certificate:** renew the app profile using the
  matching distribution certificate, then replace the relevant secrets.
- **Duplicate build:** rerun the release; the attempt suffix changes. If the
  repository's Actions history is reset, choose a higher marketing version or
  restore a build numbering range above existing App Store Connect builds.
- **Processing timeout:** take the delivery UUID from `delivery.json` or logs
  and dispatch with `verify_delivery_id`. This checks processing only.
- **Apple rejection:** inspect the delivery JSON and App Store Connect message.
  Upload success does not mean beta review or public App Store approval.

## Verification boundary

Local unsigned archives verify compilation and packaged configuration. They
cannot prove certificate access, IPA export, App Store Connect authorization,
Apple processing, tester-group distribution or real-device behavior. A release
is ready only after those steps have real evidence. See
[verification notes](verification.md) and ignored `.artifacts/testflight-pipeline/`
for this implementation's local results.
