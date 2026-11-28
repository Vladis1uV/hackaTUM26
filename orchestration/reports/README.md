# Reports

The agent writes `T-NNN.md` here as the last commit of its branch. The orchestrator reads
these at each checkpoint instead of re-reading the code, so write what a reviewer who was
not there needs.

## Template

```markdown
# Report T-NNN <title>

- Branch: <branch>
- Agent: <tool and model>
- Human owner: <github login>

## Done
What now works, in plain sentences.

## Verified
What was run and what it showed: build, device, emulator, tests. Say what was not checked.

## Not done
Acceptance items left open, and why.

## Needs from others
Shared-file or contract changes this work is waiting for. Empty if none.

## Problems with the platform or tooling
Anything worth the README's platform-feedback section.

## Notes for the orchestrator
Surprises, wrong assumptions in the task, suggested follow-ups.
```
