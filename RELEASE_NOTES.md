# Skydive Speak 2.0.0-beta5

Formerly Say This. A small macOS voice box for Skydive, unofficial and independent.

## What changed

- The project, app display name, floating panel, menu bar, settings, executable product command, repository and new download filenames now use **Skydive Speak**.
- The existing bundle identifier, preferences and Keychain item are preserved. Quit and replace the old Say This app when upgrading; macOS may ask once when cloud voice is first used in this new ad-hoc-signed build. No key is required for the Mac's built-in voice.
- The beta4 lazy Keychain access, cancellation and fallback fixes are unchanged. Existing releases have not been removed or modified.

## Download

Requires macOS 13 or later. Download the unnotarized ZIP and `SHA256.txt` from Releases and check the checksum using the README instructions. The ZIP includes Apple silicon and Intel binaries; Intel runtime has not been tested.

## Tests

The existing offline core checks cover lazy reads, concurrency, cancellation, and simulated cloud voice failures. The rebrand does not change cloud voice behavior. No live cloud audio or Skydive voice session was started as part of this rebrand.

MIT, copyright (c) 2026 Maverick Jackson.
