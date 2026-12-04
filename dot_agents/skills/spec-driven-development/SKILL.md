---
name: spec-driven-development
description: |-
  Lightweight SDD with a Kiro-style Requirements → Design → Tasks → Implementation workflow.

  When to use:

  - Requests spec-driven development or SDD.
  - Wants a lightweight spec before implementation.
  - Needs reviewed requirements, design, and tasks to guide a coding agent.
license: MIT
metadata:
  category: software-development
---

# Spec-Driven Development

Use a lightweight, spec-first workflow:

**Requirements → Design → Tasks → Implementation**

The spec is the shared source of truth for the user and coding agent. Its purpose
is to remove ambiguity before coding, not to produce exhaustive documentation.

## When To Use

Use this skill when the user:

- Requests spec-driven development or SDD.
- Wants a lightweight spec before implementation.
- Needs reviewed requirements, design, and tasks to guide a coding agent.

Do not suggest the full workflow for a trivial, well-understood edit unless the
user requests it. Keep artifacts proportional to the change.

## Core Principles

- Requirements define behavior and rationale; design defines implementation.
- Inspect the codebase before brownfield design; do not invent architecture.
- Make acceptance criteria testable and tasks traceable to requirements.
- Record uncertainty explicitly; do not silently guess.
- Prefer small reviewable increments over exhaustive up-front documentation.
- Revise the spec when implementation reveals a material mismatch.

## Artifact Location

Follow an existing project convention such as `specs/`, `docs/specs/`, or
`.kiro/specs/` without requiring separate approval.

If no clear convention exists, choose a format based on the change size and
state the proposed path before creating files.

For a small, bounded change, use one compact file:

```text
docs/specs/<feature-slug>.md
```

Use `Requirements`, `Design`, and `Tasks` as sections in that file.

For a medium or larger change, use the Kiro-style three-file form:

```text
docs/specs/<feature-slug>/
├── requirements.md
├── design.md
└── tasks.md
```

Use the same requirement IDs and review rules in either form.

## Feature slug

Derived from the context of the problem, if a ticket is available use:

```text
<ticket>-<feature-slug>
```

For example:

```text
TICKET-1234-refactor-foo-package
```

## Workflow

### Review Gates

- By default, review each artifact before drafting the next.
- Draft all artifacts together when the user requests a complete first draft.
- Stop early when an unresolved decision blocks safe progress.
- Do not implement until the user explicitly authorizes implementation.

### 1. Establish Scope

Before drafting:

1. Inspect relevant project instructions, specs, code, tests, and interfaces.
2. Confirm the goal, scope, non-goals, and material unknowns.
3. Choose an appropriately sized format in the project’s spec location.

Ask the user about decisions that block a safe spec. For other uncertainty,
state a reasonable assumption. Record questions where they naturally belong and
omit empty `Open Questions` sections.

### 2. Write Requirements

Describe desired behavior without prescribing implementation details.

Use this structure, omitting empty optional sections:

```markdown
# <Feature> Requirements

## Goal

<Problem and desired outcome.>

## Scope

### In Scope

- ...

### Out of Scope

- ...

## Requirements

### R1. <Requirement name>

**User story or outcome:** <Who needs what and why, or a direct outcome.>

#### Acceptance Criteria

- **R1.1** GIVEN <context> WHEN <event> THEN <observable result>.
- **R1.2** <Declarative and verifiable criterion when clearer>.

## Non-Functional Requirements

- <Measurable constraint relevant to this change.>

## Open Questions

- <Question or stated assumption.>
```

Requirements rules:

- Number requirements and acceptance criteria so tasks can reference them.
- Use a user story only when a meaningful actor and benefit exist.
- Prefer GIVEN/WHEN/THEN for behavior; use declarative criteria when clearer.
- Describe observable outcomes, including relevant errors and boundary behavior.
- Make each criterion verifiable with a test or explicit inspection.
- Avoid vague terms such as “fast” or “robust” unless quantified.
- Do not invent personas, constraints, or edge cases to fill the template.

### 3. Write Design

Describe the technical approach using the requirements and repository evidence.
If drafting all artifacts together, call out assumptions that affect the design.

Use only the sections needed for the change:

```markdown
# <Feature> Design

## Overview

<Approach and important constraints.>

## Existing System

<Relevant current behavior, components, and conventions.>

## Proposed Changes

<Components, interfaces, data flow, or models that will change.>

## Testing

<How the required behavior will be verified.>

## Risks and Open Questions

<Relevant risks, trade-offs, assumptions, or unresolved decisions.>
```

Design rules:

- Cite concrete repository paths and symbols where useful.
- Reuse existing patterns and dependencies unless a change is justified.
- Explain important decisions and trade-offs briefly.
- Ensure the approach covers the requirements.
- Keep code snippets illustrative; do not pre-implement the feature.
- Add error handling, security, privacy, migration, rollout, or diagrams only when relevant.

### 4. Write Tasks

Turn the design into ordered, checkable implementation tasks.

```markdown
# <Feature> Tasks

- [ ] 1. <Outcome-oriented implementation and validation task>
  - [ ] 1.1 <Concrete step, when useful>
  - Requirements: R1.1, R1.2

- [ ] 2. <Next outcome-oriented task>
  - Requirements: R2.1
```

Task rules:

- Order tasks by dependency and vertical value, not only by file or layer.
- Keep each top-level task small enough to implement and review independently.
- Include tests or validation with the behavior they verify.
- Reference the requirements each task satisfies when useful.
- Use subtasks only when they make a task clearer.
- Include documentation, migration, rollout, and cleanup only when needed.
- Replace vague tasks with concrete behavior and verification.

### 5. Implement From the Spec

When the user authorizes implementation:

1. Re-read the approved spec and inspect the relevant working tree.
2. Implement one coherent task at a time with its tests or validation.
3. Preserve unrelated changes and stop when conflicts cannot be resolved safely.
4. Pause and revise the spec with the user if a material mismatch appears.
5. Report completed tasks, validation results, and agreed deviations.

Do not change an approved requirement merely to make implementation easier.

## Readiness Check

Before implementation, verify:

- Requirements are clear and testable.
- Design reflects the repository and covers the required behavior.
- Tasks provide an implementation order and appropriate validation.
- No unresolved question blocks safe implementation.

## Maintaining The Spec

Keep the spec aligned with material implementation decisions. Retain or remove
it according to repository convention.

This workflow is spec-first. Do not assume that specs are permanent or that code
must be generated and never edited.

## Reference

This workflow is inspired by the lightweight Kiro approach described in:

- https://martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html
