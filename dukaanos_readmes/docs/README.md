# Project Documentation

This directory contains the product and engineering documents used to plan, implement, verify, and review DukaanOS.

## Required documents

| Document | Purpose | Must answer |
|---|---|---|
| `PRD.md` | Product requirements | Who uses the app, what problems it solves, what each feature must do, and how success is measured? |
| `ARCHITECTURE.md` | Technical design | How do Flutter, Supabase, database functions, storage, AI, and messaging fit together? |
| `IMPLEMENTATION_PLAN.md` | Milestones and tasks | What will be built, in what order, and what proves each task is done? |
| `DECISIONS.md` | Architecture decision record | Which important choices were made, why, and what alternatives were considered? |
| `TEST_PLAN.md` | Verification strategy | How will business logic, database security, integrations, and user journeys be tested? |
| `PROGRESS.md` | Current delivery status | Which milestone and tasks are complete, blocked, failed, or awaiting review? |

## Documentation rules

- Keep requirements, architecture, implementation tasks, and tests consistent with each other.
- Give each requirement a stable identifier where practical (for example, `ORD-001` or `LED-004`). Reference those identifiers in implementation tasks and tests.
- Describe observable behavior and acceptance criteria rather than prescribing unnecessary implementation detail in the PRD.
- Record meaningful technical changes in `DECISIONS.md`; do not silently change the agreed architecture.
- Update the implementation plan and progress tracker after each verified milestone.
- Separate implemented behavior from planned behavior and known limitations.
- Do not mark a task or milestone complete without test or inspection evidence.
- Record unresolved assumptions and assign an owner rather than hiding ambiguity.

## Milestone review checklist

Before approving a milestone, review:

- [ ] Scope matches the approved implementation plan.
- [ ] Acceptance criteria are demonstrably satisfied.
- [ ] Relevant automated tests pass.
- [ ] Database migrations and RLS policies are reviewed where applicable.
- [ ] Failure and retry paths have been considered.
- [ ] No secrets or real customer data were committed.
- [ ] Manual UI verification has been performed where applicable.
- [ ] Known issues and limitations are documented.
- [ ] `PROGRESS.md` reflects the actual state.
- [ ] The team explicitly approves the next milestone.

## Suggested status values

Use these consistently in task lists:

- `NOT STARTED`
- `IN PROGRESS`
- `BLOCKED`
- `NEEDS REVIEW`
- `TEST FAILED`
- `VERIFIED COMPLETE`

`VERIFIED COMPLETE` requires evidence. It must not be used as a synonym for “code written”.
