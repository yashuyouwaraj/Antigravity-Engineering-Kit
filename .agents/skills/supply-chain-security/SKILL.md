---
name: supply-chain-security
description: >-
  Perform software composition analysis (SCA), lockfile integrity checks, CycloneDX/SPDX SBOM
  generation, SLSA provenance and Cosign signing guidance, dependency confusion defense, and
  license policy enforcement.
---

# Supply-Chain Security

Use this skill for dependency and lockfile integrity, SCA, SBOM generation, build provenance, artifact signing, dependency confusion defense, and license compliance.

## Boundaries & Reuse

- **Reuse Phase 7 & 10:** Apply Phase 7 license gates (`core/reuse/`) and Phase 10 primary-source licensing distinctions (`references/upstream-sources.yaml`).
- **Lockfile Safety:** `Get-QualityProfile.ps1` records lockfile presence and path only—never read lockfile bodies during discovery or infer runtime usage from lockfile presence alone.
- **Asset Licensing Distinction:** Keep engine, rule pack, CLI/query, commercial edition, and dataset licenses strictly separate.
- **Core Reference:** See [`core/quality/supply-chain-and-compliance.md`](../../../core/quality/supply-chain-and-compliance.md) and [`core/quality/README.md`](../../../core/quality/README.md).

## Workflow

1. **Inventory (Read-Only):** Run `scripts/quality/Get-QualityProfile.ps1 -AsJson` to inventory lockfiles, SBOM configs, provenance/signing configs, and dependency-audit configs.
2. **SCA & Reachability:** Identify direct and transitive CVEs (OSV-Scanner, Trivy, Grype); prioritize reachable, exploited (KEV) vulnerabilities.
3. **SBOM & Provenance:** Generate CycloneDX or SPDX SBOMs (Syft, Trivy) and verify SLSA provenance / Cosign signatures on release artifacts.
4. **Registry & Confusion Defense:** Enforce scoped private registry resolution (`.npmrc`, `pip.conf`, `NuGet.Config`) and inspect install scripts before adding packages.
5. **License Enforcement:** Classify dependencies against permissive, weak-copyleft, strong-copyleft/network, and source-available tiers; flag restricted licenses for explicit approval.
