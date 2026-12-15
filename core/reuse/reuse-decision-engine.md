# Deterministic Reuse Decision Engine

The Phase 7 Reuse Decision Engine provides deterministic, testable, transparent evaluation of reuse candidates. Given identical candidate evidence, scoring inputs, and gate flags, the engine always produces the exact same numerical score and classification.

## 1. Hard Override Gates (Evaluated First)

Hard gates **always override numerical scores**. A candidate that scores `100/100` on similarity is still blocked if any hard gate fails.

| Gate | Trigger Condition | Forced Classification | Required Action |
|---|---|---|---|
| **Security Gate** | Known vulnerability, unsafe execution (`eval`, injection, hardcoded secret, broken auth/crypto), or unpatched CVE | `REJECT` | Block reuse; document security risk; select safe alternative or build minimal safe implementation |
| **License Gate** | Incompatible license (`AGPL-3.0`, `GPL`, `NONE`, `UNKNOWN` for bundled code) | `REJECT` | Block reuse; prefer `MIT` / `Apache-2.0` / `BSD` or standard library |
| **Compatibility Gate** | Incompatible runtime, OS, language version, or breaking platform constraint (e.g., POSIX-only binary on Windows PS 5.1, non-Gemini model dependency) | `REJECT` | Block reuse; select compatible asset or build native equivalent |
| **Bounded-Context Gate** | Candidate belongs to a different domain/bounded context where direct coupling would leak domain invariants | `ADAPT` (if clean isolation wrapper is feasible and score >= 45) or `BUILD` (if domains must remain decoupled) — **never `REUSE` or `EXTEND`** | Preserve domain boundary; never merge distinct bounded contexts based on textual similarity |

## 2. Additive Scoring Rubric (0–100 Scale)

Each criterion is scored as a bounded non-negative integer and summed deterministically:

| Criterion | Key | Max Points | Scoring Guidance |
|---|---|---:|---|
| **Functional & Semantic Match** | `FunctionalMatch` | `35` | `30–35`: direct behavior match; `20–29`: close match needing minor extension; `10–19`: partial overlap; `0–9`: weak/no match |
| **Interface & Type Compatibility** | `InterfaceCompatibility` | `20` | `16–20`: compatible signatures/types/props; `8–15`: minor adapter needed; `0–7`: incompatible contract |
| **Existing Usage & Test Confidence** | `TestConfidence` | `20` | `16–20`: actively used with paired passing tests; `8–15`: partial coverage or callers; `0–7`: untested/unverified |
| **Maintenance & Extensibility** | `Maintainability` | `15` | `12–15`: clean ownership, readable, safe to extend; `6–11`: moderate coupling; `0–5`: brittle/deprecated |
| **Low Integration Effort & Duplication Reduction** | `IntegrationEffort` | `10` | `8–10`: drop-in or tiny diff eliminating duplication; `4–7`: moderate wiring; `0–3`: high wiring cost |

- **Clamping:** Each criterion is clamped to `[0, Max]`. Total score = sum of the 5 clamped integers (`0..100`).
- **Determinism:** No randomness, timestamps, or LLM-only heuristics enter the scoring calculation. Identical inputs always yield identical `(Score, Classification, GateStatus, Reason)`.

## 3. Five-Way Classification Rules

Evaluated in strict priority order:

1. **`REJECT`**: Any of `SecurityFailed`, `LicenseFailed`, or `CompatibilityFailed` is `true`.
2. **Bounded-Context Override (`BoundedContextMismatch = true`)**:
   - Never emits `REUSE` or `EXTEND`.
   - If `AdapterFeasible = true` and `TotalScore >= 45`: emits `ADAPT` (with explicit domain-isolation wrapper requirement).
   - Otherwise: emits `BUILD` (keep bounded contexts independent).
3. **`REUSE`** (`TotalScore >= 80`, all hard gates pass, `RequiresExtension = false`, `InterfaceMismatch = false`):
   - Use the existing asset as-is. Verify callers and paired tests.
4. **`EXTEND`** (`TotalScore >= 60`, all hard gates pass, backward-compatible additive change):
   - Applies when `TotalScore` is `60–79`, OR when `TotalScore >= 80` and `RequiresExtension = true` (e.g., existing UI component missing a variant prop).
   - Add an additive, backward-compatible prop/parameter/method; preserve existing callers and tests.
5. **`ADAPT`** (`TotalScore >= 45` and `< 60`, OR `InterfaceMismatch = true` with `TotalScore >= 45` and `AdapterFeasible = true`):
   - Wrap the existing asset behind a thin adapter/facade to translate contracts or isolate boundaries.
6. **`BUILD`** (`TotalScore < 45` or no suitable candidate):
   - Justify the smallest new implementation; propose recording the new reusable asset in `.engineering/reusable-assets.md` after verification.

## 4. Mapping to `.agents/rules/reuse-first.md`

`.agents/rules/reuse-first.md` remains unchanged and defines the high-level **Take / Borrow / Build** discipline:
- **Take** → `REUSE`
- **Borrow** → `EXTEND` or `ADAPT`
- **Build** → `BUILD`
- **Fix broken reuse safely** → `REJECT` (never reuse insecure/broken code)
