# Context Measurement & Benchmarking Framework

## 1. Measured vs. Estimated Telemetry

Antigravity does not expose a native per-turn token-counter API to PowerShell scripts. Therefore, `scripts/optimization/measure-context.ps1` strictly separates:

- **Measured metrics:** Exact file count, total bytes, character count, tool/command invocation count, and elapsed milliseconds.
- **Estimated tokens:** `ceiling(total_bytes / 4.0)` — always labeled `~N est. tokens` and never claimed as billed provider token telemetry.

## 2. Baseline vs. Optimized Benchmark Protocol

To evaluate Phase 5 optimizations reproducibly on any repository:

1. **Baseline Workflow (Unbounded / Full-Set):**
   - Load all matching docs/files in target scope without relevance ranking or line bounds.
   - Use verbose handoff context.
   - Record: `files_loaded`, `bytes_loaded`, `est_tokens`, `repeated_reads`, `elapsed_ms`, `verification_complete`.
2. **Optimized Workflow (Tier 0–4 + Ranking + Budget + Delta Handoff):**
   - Run `measure-context.ps1 -TargetPath <repo> -Query "<task>" -TopK <K>` to select ranked candidates.
   - Load only ranked `TopK` files (bounded to relevant line ranges) and compressed delta handoffs.
   - Record the same 6 metrics.
3. **Pass Criteria:**
   - Measurable reduction in `bytes_loaded` / `est_tokens` / `files_loaded`.
   - **100% verification completeness** (all target dependencies, callers, and validators still pass).
