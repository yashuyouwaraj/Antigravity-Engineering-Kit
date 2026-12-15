# Project-Specific Memory Templates

## Purpose

When the kit is installed into a target repository, it should create or adopt a small `.engineering/` directory containing project-specific knowledge. This knowledge is separate from the reusable kit.

Suggested target repository layout:

```text
target-project/
├── .engineering/
│   ├── PROJECT_INDEX.md
│   ├── ARCHITECTURE.md
│   ├── CURRENT_STATE.md
│   ├── REUSABLE_ASSETS.md
│   ├── COMPONENT_CATALOG.md
│   ├── API_CATALOG.md
│   ├── DECISIONS.md
│   ├── TESTING.md
│   └── KNOWN_ISSUES.md
└── ...existing project files...
```

Do not overwrite existing documentation. If an equivalent file exists, map to it or propose a merge.

## PROJECT_INDEX.md

```markdown
# Project Index

- Project name:
- Purpose:
- Primary technologies:
- Repository root:
- Main entry points:
- Build/test commands:
- Architecture summary:
- Important directories:
- Current branch/commit:
- Last verified:
- Links to other .engineering documents:
```

## ARCHITECTURE.md

```markdown
# Architecture

- System overview:
- Major modules/services:
- Data flow:
- External integrations:
- Database and storage:
- Authentication/authorization:
- Deployment/runtime:
- Key architectural constraints:
- Evidence/source files:
- Last verified commit/date:
```

## CURRENT_STATE.md

```markdown
# Current State

- Current milestone:
- Completed work:
- In-progress work:
- Blockers:
- Known regressions:
- Recent verified changes:
- Next planned work:
- Last verified commit/date:
```

## REUSABLE_ASSETS.md

```markdown
# Reusable Assets

| Asset | Type | Location | Purpose | How to reuse | Constraints |
|---|---|---|---|---|---|
```

Include reusable components, hooks, services, utilities, shared packages, schemas, API clients, and test helpers.

## COMPONENT_CATALOG.md

```markdown
# Component Catalogue

| Component | File | Props/API | Dependencies | Existing usage | Notes |
|---|---|---|---|---|---|
```

Keep this catalogue focused on reusable/high-value components. Do not inventory every trivial component.

## API_CATALOG.md

```markdown
# API Catalogue

| Method | Route | Handler | Auth | Request/Response schema | Consumers |
|---|---|---|---|---|---|
```

Include external APIs, internal endpoints, event contracts, and versioning notes where relevant.

## DECISIONS.md

```markdown
# Architecture & Engineering Decisions

## DEC-001: <short title>

- Date:
- Status: proposed / accepted / superseded
- Context:
- Decision:
- Alternatives:
- Consequences:
- Related files/PR/commit:
```

Record decisions that affect future work. Do not record every small implementation detail.

## TESTING.md

```markdown
# Testing Guide

- Unit test command:
- Integration test command:
- E2E test command:
- Lint command:
- Type-check command:
- Build command:
- Security checks:
- Test data/setup:
- Environment requirements:
- Known flaky tests:
- Last verified:
```

## KNOWN_ISSUES.md

```markdown
# Known Issues

| Issue | Impact | Reproduction | Suspected cause | Workaround | Status |
|---|---|---|---|---|---|
```

## Memory maintenance rules

- Update only documents affected by a verified change.
- Add evidence references such as file paths, commit IDs, test commands, or issue IDs.
- Mark uncertain information as unverified.
- Include a last-verified date or commit for volatile facts.
- Remove stale facts or mark them superseded.
- Keep summaries short and link to source files.
- Never treat these files as more authoritative than the repository itself.
- Never store credentials, secrets, or unnecessary sensitive personal data.
