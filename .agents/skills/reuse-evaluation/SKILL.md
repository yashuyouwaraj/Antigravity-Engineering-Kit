---
name: reuse-evaluation
description: Evaluate discovered reuse candidates using the deterministic 0-100 scoring model, hard security/license/compatibility/bounded-context gates, and 5-way classification (REUSE, EXTEND, ADAPT, BUILD, REJECT).
---

# Reuse Evaluation

Use this skill after `reuse-discovery` to produce a deterministic, verifiable reuse decision before editing or creating code.

## Step 1: Evaluate Hard Override Gates First

Hard gates **always override numerical scores**:

1. **Security Gate (`SecurityFailed`):** Known vulnerability, unsafe execution, hardcoded secret, or broken auth/crypto → **`REJECT`**.
2. **License Gate (`LicenseFailed`):** Incompatible license (`AGPL-3.0`, `GPL`, `NONE`, `UNKNOWN` for bundled code) → **`REJECT`**.
3. **Compatibility Gate (`CompatibilityFailed`):** Incompatible OS, shell (must work on Windows PowerShell 5.1 when targeting kit scripts), runtime, or non-Gemini model dependency → **`REJECT`**.
4. **Bounded-Context Gate (`BoundedContextMismatch`):** Candidate lives in a different domain boundary → **never `REUSE` or `EXTEND`**. Emit **`ADAPT`** only if a clean isolation wrapper is feasible and score >= 45; otherwise emit **`BUILD`**.

## Step 2: Score Deterministically (0–100 Additive Rubric)

| Criterion | Max |
|---|---:|
| Functional & Semantic Match | +35 |
| Interface & Type Compatibility | +20 |
| Existing Usage & Test Confidence | +20 |
| Maintenance & Extensibility | +15 |
| Low Integration Effort & Duplication Reduction | +10 |

Evaluate via `scripts/reuse/Find-ReusableAssets.ps1 -EvaluateDecision` (deterministic, testable PowerShell 5.1 engine) so identical evidence always yields identical `(score, classification)`.

## Step 3: Apply Five-Way Classification

- **`REUSE`** (`>= 80`, all gates pass, no extension/interface mismatch): Use as-is; verify callers and paired tests.
- **`EXTEND`** (`60–79`, or `>= 80` with additive variant/prop needed): Extend with minimal backward-compatible changes; preserve existing callers and tests (Variant-First Rule for UI components).
- **`ADAPT`** (`45–59`, or interface/boundary mismatch with feasible adapter): Wrap behind a thin adapter/facade to isolate contracts or bounded contexts.
- **`BUILD`** (`< 45` or no suitable candidate): Justify the smallest net-new implementation. After verification, propose recording the new reusable asset in `.engineering/reusable-assets.md`.
- **`REJECT`**: Block reuse of unsafe, license-incompatible, or incompatible candidates and document the gate reason.

## Escalation Rule

Only escalate to Phase 6 research (`context7`, `exa`, or offline `search_web` fallback) when local manifests and code cannot verify an external package's API, license, or security advisory.

## References

- `core/reuse/reuse-decision-engine.md`
- `core/reuse/domain-and-dependency-reuse.md`
- `core/reuse/validation-and-fixtures.md`
