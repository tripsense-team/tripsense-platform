# Feature Plan Index

Historical feature specifications have been removed from the working tree. This index and the reusable templates remain for future approved work. Use Git history to inspect earlier plans and their recorded status.

## Active Plans

No feature plans are currently registered in the working tree.

| Feature | Status | Affected Services | Documentation |
| --- | --- | --- | --- |

## Adding a Plan

1. Follow the [feature planning workflow](../workflows/multi-agent-feature-workflow.md).
2. Copy the [single-file template](_template/feature-plan-template.md) to `docs/features/<feature-name>.md`.
3. Register the plan in the table above and request human approval.
4. Begin application implementation only after explicit approval of the plan.

Historical approvals must not be inferred from the absence of a plan or from existing application code.

## Statuses

- `DRAFT`: requirements are being prepared.
- `WAITING_FOR_APPROVAL`: the plan is ready for human review; implementation remains blocked.
- `APPROVED`: a human explicitly approved the plan.
- `IMPLEMENTING`: approved implementation is in progress.
- `DONE`: implementation, verification, and review are complete.
- `SUPERSEDED`: another plan replaces the scope; this status does not authorize implementation.

The plan uses `STATUS: WAITING_FOR_HUMAN_APPROVAL` at the human review gate, as required by the [root agent rules](../../AGENTS.md).

## Related

- [Engineering Guides](../index.md)
- [Feature Templates](_template/index.md)
- [TripSense Architecture](../architecture/tripsense-architecture.md)
