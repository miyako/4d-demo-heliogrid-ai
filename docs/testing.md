# Testing and evidence

Environment: 4D 21.3 LTS (build 100719), macOS.

```bash
tools/test.sh
```

```bash
tools/evidence.sh
```

`test.sh` compiles the project and runs the automated suite on a new scratch data file, headless. `evidence.sh` opens the real application twice on a new data file (scripted walk-through, then reopen) and needs a logged-in macOS session and a network connection. Both write to `validation-out/`, which is not committed; `test.sh` clears it, so run `test.sh` first. Set `FOURD` to use another 4D installation.

## What each kind of check is

| Kind | What was done | Result | Evidence |
|---|---|---|---|
| Static validation | 16 forms against the 4D form JSON schema; catalog against its DTD. Not part of the scripts above. | all valid | [form-schema-validation.txt](evidence/form-schema-validation.txt) |
| Compilation | `Compile project` | success, no diagnostics | [compile.json](evidence/compile.json) |
| Automated functional tests | Service-level suite in full 4D, headless | 88 of 88 passed | [test-results.txt](evidence/test-results.txt) |
| GUI acceptance | Real windows; a script calls the same handlers as the buttons and captures the screen | 18 of 18 passed | [gui-results.txt](evidence/gui-results.txt) |
| Persistence after reopen | Second launch on the same data file | 6 of 6 passed | [gui-reopen.txt](evidence/gui-reopen.txt) |
| Real mouse and keyboard interaction | none | not tested | |
| Static design previews | the two concept sketches in [design.md](design.md) | not a test | |

Screenshots in [screenshots/](screenshots/) and PDFs in [evidence/samples/](evidence/samples/) come from those runs.

## Coverage of the automated suite

Sample data integrity, relationships, domain calculations and penalties, search, parsing of weather and geocoding fixtures, fault and work-order state transitions, duplicate prevention, rollback, scheduling conflicts, preventive generation idempotence, document issue and PDF pagination, preference persistence (including a damaged file), chart rendering, demo reset.

## Acceptance instructions for a reviewer

1. Open the project with a new data file. Expect 12 sites on **Assets** and 6 open faults on **Overview**.
2. Follow the [guided tour](user-guide.md#guided-tour) with your own clicks.
3. On **Planner**, try to schedule a second order in a taken slot: expect a refusal naming the holder.
4. In **Complete…**, ask for 5 IGBT modules: expect a refusal, and unchanged stock on **Inventory**.
5. On **Reports**, issue November 2026 for Viñedo Alto twice: the second time returns the same document.
6. Change theme and appearance, quit, reopen: the choice and your records remain.
