# Supply Chain & Compliance

## 1. Dependency & Lockfile Integrity

Supply-chain security starts with deterministic, verifiable dependency resolution:

- **Pinning & Lockfiles:** Commit lockfiles (`package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `poetry.lock`, `uv.lock`, `go.sum`, `Cargo.lock`, `packages.lock.json`) for applications and services to guarantee reproducible builds and integrity hashes.
- **Read-Only Discovery Rule:** Quality scanners (`Get-QualityProfile.ps1`) record lockfile presence and path only—they do **not** read lockfile bodies or infer actual runtime usage from lockfile presence alone.

## 2. Software Composition Analysis (SCA) & Transitive Risk

- **Direct vs. Transitive:** Most vulnerabilities enter through transitive dependencies. Use SCA tools (OSV-Scanner, Trivy, Grype, `npm audit`, `pip-audit`) to map the full dependency graph.
- **Reachability:** Prioritize vulnerabilities in packages actually imported and invoked along reachable execution paths over unused dev/test transitive packages.

## 3. SBOM Generation (CycloneDX & SPDX)

Maintain machine-readable Software Bills of Materials (SBOMs) for release artifacts:

- **CycloneDX (OWASP):** Security-focused SBOM format supporting dependencies, VEX (Vulnerability Exploitability eXchange), and cryptographic/service metadata.
- **SPDX (Linux Foundation / ISO/IEC 5962):** Licensing and compliance-focused SBOM standard for package provenance and license expression tracking (`SPDX-License-Identifier`).
- **Tooling:** Syft, Trivy, and ecosystem plugins (`cyclonedx-npm`, `cyclonedx-bom`) generate CycloneDX/SPDX JSON artifacts in CI.

## 4. Provenance & Artifact Signing (SLSA & Cosign)

- **SLSA (Supply-chain Levels for Software Artifacts):** Establish tamper-evident build provenance linking source commit, CI builder identity, and output artifact digest.
- **Cosign (Sigstore):** Sign container images, SBOMs, and release tarballs using keyless OIDC or managed KMS keys, and verify signatures + attestations before deployment.

## 5. Dependency Confusion & Typosquatting Defense

- **Scoped/Private Registries:** Configure `.npmrc`, `pip.conf`, or `NuGet.Config` so internal package scopes resolve exclusively from private registries—never fall back to public registries on 404.
- **Verification:** Audit new package names for typosquatting, verify maintainer reputation, and inspect install scripts (`postinstall`) before adding dependencies.

## 6. License Compliance Automation & Asset Distinctions

Reuse **Phase 7 license gates** (`core/reuse/`) and **Phase 10 primary-source licensing research** (`references/upstream-sources.yaml`):

| License Tier | Examples | Policy |
|---|---|---|
| **Permissive** | `MIT`, `Apache-2.0`, `BSD-2-Clause`, `BSD-3-Clause`, `ISC` | Allowed by default; preserve attribution/notices |
| **Weak Copyleft** | `MPL-2.0`, `LGPL-2.1`, `LGPL-3.0` | Conditional; review dynamic linking / file-level boundaries |
| **Strong Copyleft / Network** | `GPL-2.0`, `GPL-3.0`, `AGPL-3.0` | Restricted; requires explicit legal/user approval for distribution or network-hosted derivatives |
| **Source-Available / Custom** | `BSL-1.1`, `SSPL-1.0`, `RSALv2`, custom rule licenses | Review commercial/service restrictions explicitly |

**Critical Distinctions (Never Conflate):**

- **Engine vs. Rules:** e.g., Semgrep CLI (`LGPL-2.1`) vs. `semgrep-rules` (`Semgrep Rules License v1.0`).
- **Open CLI/Queries vs. Proprietary Engine:** e.g., CodeQL open queries (`MIT`) vs. CodeQL CLI proprietary license terms.
- **Community vs. Commercial Editions:** e.g., SonarQube Community (`LGPL-3.0`) vs. commercial editions.
- **Registries & Datasets:** Vulnerability databases (OSV `CC-BY-4.0`, NVD public domain) carry separate terms from scanner binaries.

## 7. Vulnerability Remediation Policy

- **Critical / Exploited (KEV):** Immediate triage; upgrade, patch, or apply compensating control before release.
- **High:** Remediate within sprint/release window or document explicit mitigation + expiration.
- **Medium / Low:** Batch into scheduled dependency maintenance; never suppress without rationale.
