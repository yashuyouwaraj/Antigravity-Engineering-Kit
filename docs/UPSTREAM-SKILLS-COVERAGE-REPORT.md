# Upstream Skills Coverage & Provenance Report (v1.1.0)

## 1. Summary

- **Kit Version:** `1.1.0`
- **Target Platform:** Windows 11, Windows PowerShell 5.1+, Google Antigravity Desktop (Gemini-only)
- **Manifest-Owned Paths:** `145` unique paths (`138` v1.0.0 baseline + `7` v1.1.0 additions)
- **Installer Profiles:** `11` selective profiles (`core`, `agents`, `memory`, `optimization`, `research`, `reuse`, `frontend`, `motion`, `backend`, `quality`, `ai`) + `full-kit` bundle

## 2. Adopted & Updated Skills

| Local Skill / File | Profile | Upstream Source | Exact Upstream Path / Reference | License | Adaptation Notes (Gemini-only / Windows 11) |
|---|---|---|---|---|---|
| `.agents/skills/spec-driven-development/SKILL.md` | `agents` | `addyosmani/agent-skills` | `skills/spec-driven-development/SKILL.md` | MIT | Integrated with Gravitas `task-contracts`, `agent-handoff`, `reuse-discovery`, and `.agents/rules/approval-policy.md`; removed Claude-specific slash-command assumptions. |
| `.agents/skills/systematic-debugging/SKILL.md` | `quality` | `obra/superpowers` | `skills/systematic-debugging/SKILL.md` | MIT | Adapted 4-phase root-cause workflow for Windows 11 / PowerShell 5.1, `git bisect`, and Gravitas Invariant 4 (no byte-identical retries); omitted bash-only helper scripts. |
| `.agents/skills/code-review/SKILL.md` | `quality` | `addyosmani/agent-skills`, `obra/superpowers` | `skills/code-review-and-quality/SKILL.md`, `skills/requesting-code-review/SKILL.md` | MIT | Unified 5-axis review with `BASE_SHA..HEAD_SHA` diff grounding and Gravitas `VERDICT: PASS/FAIL` output format. |
| `.agents/skills/playwright-e2e/SKILL.md` | `quality` | `microsoft/playwright` | `docs/` (locators, assertions, trace viewer) | Apache-2.0 | Scoped to deterministic E2E test authoring and `npx playwright test` on Windows 11; complements `visual-quality-assurance` and Antigravity's built-in `browser` subagent without duplicating them. |
| `.agents/skills/ai-rag-architecture/SKILL.md` | `ai` | `muratcankoylan/Agent-Skills-for-Context-Engineering` | `skills/memory-systems/SKILL.md` | MIT | Covers application-level RAG (chunking, hybrid retrieval, reranking, ACL filtering, `Recall@K`/faithfulness); explicitly preserves `.engineering/` Tier 0–4 deterministic retrieval boundary. |
| `.agents/skills/ai-security-and-guardrails/SKILL.md` | `ai` | `RedHatProductSecurity/prodsec-skills`, `muratcankoylan/Agent-Skills-for-Context-Engineering` | `skills/prompt-injection-mitigation/SKILL.md`, `skills/memory-systems/SKILL.md` | Apache-2.0, MIT | Covers direct/indirect prompt injection, RAG tenant isolation, MCP tool least-privilege/confirmation gates, output encoding, and adversarial testing. |
| `.agents/skills/frontend-engineering/SKILL.md` | `frontend` | `pbakaus/impeccable`, `addyosmani/agent-skills` | `.agents/skills/impeccable/SKILL.md`, `skills/frontend-ui-engineering/SKILL.md` | Apache-2.0, MIT | Added anti-"AI slop" visual grounding, minimal derived state, and semantic HTML/ARIA-first guidance while preserving Phase 8/9 boundaries. |

## 3. Installer & Registry Integration

- Added `ai` profile in `scripts/installer/kit-profiles.json` (`depends_on: ["core"]`) containing `ai-rag-architecture/SKILL.md` and `ai-security-and-guardrails/SKILL.md`.
- Integrated `spec-driven-development/SKILL.md` into `agents` profile and `systematic-debugging/SKILL.md`, `code-review/SKILL.md`, `playwright-e2e/SKILL.md` into `quality` profile.
- Added `ai` to the `full-kit` bundle (`11` profiles total) and `docs/UPSTREAM-SKILLS-COVERAGE-REPORT.md` to `kit_only_files`.
- Updated `scripts/validate-installer.ps1` (Fixture 6 `11` profiles, Fixture 26 `145` manifest paths and `1.1.0` version, plus Fixture 34 `AI profile installation`).

## 4. Verification & Integrity Summary

- Validation executed via `scripts/validate.ps1` and `scripts/validate-installer.ps1` (including PowerShell 5.1 AST checks, manifest/profile parity, and 34 isolated installer fixtures).
- Protected baseline assets (`project-context/` 10 files, `.agents/rules/` 5 files, `.agents/agents/` 2 files, `configs/mcp.example.json`, `LICENSES.md`) verified unchanged via SHA256 comparison.
- Independent Gravitas `investigator`, `impact-auditor`, and `verifier` reviews requested and recorded in the release handoff.
