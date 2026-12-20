# TripSense Engineering Guides

Shared instructions for coding, review, agent prompts, architecture, and repository operations.

## Coding Standards

- [Root Agent Rules](../AGENTS.md)
- [Web Agent Rules](../apps/web/tripsense/AGENTS.md)
- [Web Feature Development](../.agents/skills/web-feature-development/SKILL.md)
- [Web UI Component Patterns](../.agents/skills/web-ui-component-patterns/SKILL.md)
- [Frontend i18n Standards](I18N_STANDARDS.md)
- [Frontend Error Handling and Logging](ERROR_HANDLING_AND_LOGGING_STANDARDS.md)
- [UX Feedback Guidelines](UX_FEEDBACK_GUIDELINES.md)
- [Mobile Development Guide](../apps/mobile/tripsense/README.md)
- [Mobile Design Rules](../apps/mobile/tripsense/DESIGN.md)

## Agent Prompts and Review

- [Feature Planning Workflow](workflows/multi-agent-feature-workflow.md)
- [Feature Planning Skill](../.agents/skills/feature-planning/SKILL.md)
- [Feature Implementation Skill](../.agents/skills/feature-implementation/SKILL.md)
- [PR Review Checklist](../.agents/skills/pr-review/SKILL.md)
- [Pull Request Template](../.github/pull_request_template.md)
- [Architecture Review](../.agents/skills/architecture-review/SKILL.md)
- [Database Review](../.agents/skills/database-review/SKILL.md)
- [Security Review](../.agents/skills/security-review/SKILL.md)
- [Testing and Verification](../.agents/skills/testing/SKILL.md)
- [Mobile UI Audit Prompt](../apps/mobile/tripsense/UI_AUDIT_PROMPT.md)
- [Feature Plan Template](features/_template/feature-plan-template.md)
- [Feature Plan Index](features/index.md)

## Shared Architecture

- [TripSense Architecture](architecture/tripsense-architecture.md)
- [Service Boundaries](architecture/service-boundaries.md)
- [Monetization and Cash Flow](architecture/monetization-and-cash-flow.md)
- [Services](services/index.md)
- [Domains](domain/index.md)
- [Architecture Decision Records](adr/index.md)

## Setup and Deployment

- [Repository Setup](../README.md)
- [Ubuntu VPS Deployment](workflows/vps-deployment.md)
- [iOS Build Runbook](ios-build/README.md)

## Documentation Scope

Keep reusable engineering guidance, prompts, templates, architecture, and operational runbooks here. Historical feature specifications, demos, roadmaps, and session reports have been removed from the working tree; consult Git history when that context is needed.

New feature work still requires a single approved plan under `docs/features/<feature-name>.md` before application code changes. Register new plans in the [feature plan index](features/index.md). Removing an old specification does not grant implementation approval.
