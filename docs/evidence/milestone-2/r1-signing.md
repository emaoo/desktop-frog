# R1. Signing: passed

App commit `531c78f6bba5144e049ccf480d135b6675cb215d`. Checked 13 December 2026, 00:28. Neither copy was opened for this check.

| Part | Result | Fact |
|---|---|---|
| Milestone copy, `build/milestones/M2/Frog.app` | **passed** | all 5 lines of `check-app.sh` pass, exit 0 |
| `build/Frog Dev.app` | **passed** | all 5 lines pass, exit 0 |
| The same facts from `codesign` directly | **passed** | verify exits 0; Apple Development authority; has a team; not ad hoc |
| A damaged copy is rejected | **passed** | one extra byte: script exits 1 |

## The script

`scripts/check-app.sh APP 531c78f6bba5144e049ccf480d135b6675cb215d` gave the same output for both apps:

```
PASS: signature is valid and sealed
PASS: signed by an Apple Development authority
PASS: has a team and is not ad hoc
PASS: app settings are valid
PASS: built from commit 531c78f6bba5144e049ccf480d135b6675cb215d
exit 0
```

## `codesign` directly

`codesign --verify --strict APP` printed nothing and exited 0 for both. From `codesign -dvv APP`, with the certificate holder's name and the team's code left out:

```
                 milestone copy           Frog Dev
Identifier       local.desktop-frog       local.desktop-frog.dev
Signature size   4777                     4777
Authority        Apple Development: [name withheld]   (same for both)
Authority        Apple Worldwide Developer Relations Certification Authority
Authority        Apple Root CA
TeamIdentifier   present, 10 characters   present, 10 characters
"adhoc" found    0 times                  0 times
```

## The damaged copy

The milestone copy was copied to a scratch folder with `ditto`. That copy passed. One byte was then added to the end of its program, which went from 357,408 to 357,409 bytes:

```
FAIL: signature is valid and sealed
PASS: signed by an Apple Development authority
PASS: has a team and is not ad hoc
PASS: app settings are valid
PASS: built from commit 531c78f6bba5144e049ccf480d135b6675cb215d
exit 1
```

`codesign` said: `main executable failed strict validation`. The real milestone copy still passed afterward. The damaged copy was never opened and has been deleted.
