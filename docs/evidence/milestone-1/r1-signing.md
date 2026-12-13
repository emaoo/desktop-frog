# R1. Signing (milestone 1)

- App commit under test: 1dd277c31524a43b9cae13e355b413d5ca0ece93
- Date: 2026-12-12 (Pacific time)
- Evaluator: app evaluator, no code edited. Neither saved copy was opened.
- The certificate holder's name and email are left out on purpose. The line is shown as `<holder redacted>`.

## Result: **passed**

## 1. `scripts/check-app.sh` on the saved milestone copy

Command: `scripts/check-app.sh build/milestones/M1/Frog.app 1dd277c31524a43b9cae13e355b413d5ca0ece93` (exit 0)

```
PASS: signature is valid and sealed
PASS: signed by an Apple Development authority
PASS: has a team and is not ad hoc
PASS: app settings are valid
PASS: built from commit 1dd277c31524a43b9cae13e355b413d5ca0ece93
```

## 2. `scripts/check-app.sh` on the installed app

Command: `scripts/check-app.sh /Applications/Frog.app 1dd277c31524a43b9cae13e355b413d5ca0ece93` (exit 0). The same five PASS lines as above.
I ran it again at the end, after the app had been opened and quit, and the result was the same.

## 3. `codesign` run directly (both copies gave the same output)

`codesign --verify --strict --verbose=2 APP` exited 0 for both:
```
build/milestones/M1/Frog.app: valid on disk
build/milestones/M1/Frog.app: satisfies its Designated Requirement
/Applications/Frog.app: valid on disk
/Applications/Frog.app: satisfies its Designated Requirement
```
`codesign -dvv APP`, filtered to the identity lines:
```
Identifier=local.desktop-frog
Format=app bundle with Mach-O thin (arm64)
CodeDirectory v=20400 size=1718 flags=0x0(none) hashes=47+3 location=embedded
Signature size=4777
Authority=Apple Development: <holder redacted>
Authority=Apple Worldwide Developer Relations Certification Authority
Authority=Apple Root CA
TeamIdentifier=C9J6N346CM
```
It lists an Apple Development authority and a team. There is no `Signature=adhoc` line, so it is not ad hoc.
The two program files are byte-identical (`cmp` reported no difference).

## 4. Tamper test (it must fail)

I copied the milestone app into my scratch folder with `ditto` and appended one byte (`X`) to the end of `Contents/MacOS/Frog` in the copy. I did not open the copy.

`scripts/check-app.sh <copy> 1dd277c...` (exit 1):
```
FAIL: signature is valid and sealed
PASS: signed by an Apple Development authority
PASS: has a team and is not ad hoc
PASS: app settings are valid
PASS: built from commit 1dd277c31524a43b9cae13e355b413d5ca0ece93
```
`codesign --verify --strict <copy>` exited 1 with: `main executable failed strict validation`.
The script fails as it should. Only the "valid and sealed" line fails, which is the right one. The other lines still pass because the signature details and the settings file were not touched.

## Parts

| Part | Result |
|---|---|
| Milestone copy passes check-app.sh | **passed** |
| Installed Frog passes check-app.sh | **passed** |
| `codesign --verify --strict` exits 0 on both | **passed** |
| Apple Development authority, team C9J6N346CM, not ad hoc | **passed** |
| One-byte-changed copy fails the script | **passed** |
| R1 overall | **passed** |

`spctl` was not used. The script does not count it, and I did not use it either.
