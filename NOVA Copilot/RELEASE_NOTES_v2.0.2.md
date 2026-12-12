# NOVA Copilot for macOS 2.0.2

## Rollback to the stable 2.0.x client

- Restores the Mac app code from the 2.0.1 release, including its compact composer and hosted NOVA V8 request path.
- Removes the 2.1.x local GPU routing from this rollback build; local AutoDL inference is unavailable in this version.
- Uses build number 49 so Sparkle recognizes this rollback as newer than build 48.

## Version

- macOS marketing version: **2.0.2**
- Build number: **49**
- Supports macOS 13 or later.
- Ad-hoc signed and not notarized; macOS may ask you to approve the app the first time you open it.
