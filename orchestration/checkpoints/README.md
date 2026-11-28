# Checkpoints

Every two to three hours the orchestrator writes `CP-NN.md`. It reads the reports and PR
diffs since the last checkpoint, not the whole repository.

## Template

```markdown
# Checkpoint CP-NN, <date and time>

## Landed
Tasks merged since the last checkpoint.

## In flight
Tasks with an open branch or PR, and what blocks each.

## Drift
Where the work differs from SPEC.md or CONTRACTS.md, and the decision taken.

## Re-plan
Tasks added, split, dropped or reordered, with the reason.

## Risks
What could cost the demo, most serious first.
```
