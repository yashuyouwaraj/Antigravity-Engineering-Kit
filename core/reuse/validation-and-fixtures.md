# Phase 7 Validation & Temporary-Fixture Specification

`scripts/validate-reuse.ps1` validates Phase 7 documentation, skills, PowerShell 5.1 AST syntax, Gemini-only compliance, security hygiene, protected paths, and **12 deterministic temporary-fixture tests** executed in `$env:TEMP` and cleaned up automatically.

## 1. Twelve Temporary-Fixture Test Scenarios

| # | Scenario | Fixture Setup | Expected Deterministic Outcome |
|---:|---|---|---|
| 1 | **Exact-Match Utility → `REUSE`** | Temp repo with `src/utils/formatCurrency.ts` + paired test; scoring inputs `(35, 20, 20, 15, 10)` | Score `100`, classification `REUSE`, candidate discovered by `Find-ReusableAssets.ps1` |
| 2 | **Component Missing Variant → `EXTEND`** | Temp repo with `src/components/Button.tsx`; `RequiresExtension = $true`, scoring `(28, 18, 16, 12, 8)` | Score `82` (or `60–79` band), classification `EXTEND` |
| 3 | **Service Interface Mismatch → `ADAPT`** | Temp repo with `src/services/PaymentGateway.ts`; `InterfaceMismatch = $true`, `AdapterFeasible = $true`, scoring `(24, 8, 14, 10, 6)` | Score `62` (with interface mismatch), classification `ADAPT` |
| 4 | **No Suitable Candidate → `BUILD`** | Temp repo with unrelated files only; query for `InvoicePdfGenerator`, scoring `(5, 5, 0, 5, 2)` | `0` matching candidates, score `17`, classification `BUILD` |
| 5 | **Insecure / License-Incompatible → `REJECT`** | High-similarity candidate (`100/100`) with `SecurityFailed = $true` and second case with `LicenseFailed = $true` | Hard gate overrides score `100` → classification `REJECT` |
| 6 | **Different Bounded Context → Isolated** | Billing `calculateTax` vs. Shipping `calculateTax` (`BoundedContextMismatch = $true`) | Never `REUSE` or `EXTEND`; returns `BUILD` when `AdapterFeasible = $false` and `ADAPT` when `AdapterFeasible = $true` |
| 7 | **Duplicate Validation Logic** | Two files (`src/auth/emailValidator.ts`, `src/profile/emailValidator.ts`) defining `validateEmail` | `Find-ReusableAssets.ps1 -DetectDuplicates` flags `validateEmail` duplication across both files |
| 8 | **Existing Dependency Reuse** | `package.json` with `zod` and `pyproject.toml` with `pydantic` | `Find-ReusableAssets.ps1 -Category dependency -Query zod` surfaces installed `zod` from `package.json` (`REUSE` over adding new package) |
| 9 | **Paired Test Discovery** | `src/utils/dateParser.ts` + `src/utils/dateParser.test.ts` | Candidate output includes `paired_tests` containing `src/utils/dateParser.test.ts` |
| 10 | **Large-Repo Bounded `-TopK`** | Temp repo with `40` matching helper files; invoked with `-TopK 5` | Output contains exactly `5` candidates, deterministic order, bounded telemetry |
| 11 | **Incremental File Update** | Temp repo indexed by `Update-EngineeringIndex.ps1`, then new file `src/utils/slugify.ts` added and re-indexed | `Find-ReusableAssets.ps1` discovers `src/utils/slugify.ts` from updated `.engineering/memory-index.json` without modifying `.engineering/` |
| 12 | **Git Rename & Delete Pruning** | Temp Git repo initialized, committed, indexed, then one file `git mv`'d and another `git rm`'d, re-indexed | `Find-ReusableAssets.ps1` surfaces new renamed path and prunes old/deleted paths |

## 2. Deterministic Scoring Verification

- Fixture 01 invokes the decision engine twice with identical inputs and asserts identical `score` and `classification` (with deterministic `gate_override` and `reason` fields across all decision-engine fixtures).
- `Find-ReusableAssets.ps1` is verified strictly read-only by asserting `.engineering/reusable-assets.md` (and file timestamps/hashes in `.engineering/`) are unchanged before and after execution.

## 3. Measurement Discipline

`Find-ReusableAssets.ps1 -AsJson` reports factual local telemetry only:
- `files_inspected` (exact integer count)
- `bytes_inspected` (exact byte count)
- `estimated_tokens` (`[math]::Ceiling($bytes / 4.0)`)
- `candidate_count` and `top_k`
- `index_source` (`engineering-memory-index` or `filesystem-scan`)

No provider-side or hidden token counts are ever fabricated.
