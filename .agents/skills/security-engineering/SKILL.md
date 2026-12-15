---
name: security-engineering
description: >-
  Conduct STRIDE threat modeling, secure SDLC reviews, SAST/DAST orchestration guidance, secret
  scanning, vulnerability triage, and authorized security testing within strict non-production
  boundaries.
---

# Security Engineering

Use this skill for threat modeling, secure SDLC reviews, SAST/DAST/IAST orchestration, secret scanning, vulnerability triage, and security regression testing.

## Boundaries & Authorization

- **Active Scanning Gate:** DAST, Nuclei, fuzzing, or exploit verification **MUST NOT** run without explicit user authorization and confirmed non-production target scope.
- **Secret Safety:** Never echo, log, or commit secret values; redact any matched credential patterns immediately.
- **Evidence Honesty:** Static scanner config (`STATIC_ONLY`) is never a substitute for observed execution (`VERIFIED`).
- **Core Reference:** See [`core/quality/security-and-sast-dast.md`](../../../core/quality/security-and-sast-dast.md) and [`core/quality/README.md`](../../../core/quality/README.md).

## Workflow

1. **Discover (Read-Only):** Run `scripts/quality/Get-QualityProfile.ps1 -AsJson` to detect existing SAST, DAST, container/IaC, and secret-scanning configs.
2. **Threat Model (STRIDE):** Evaluate Spoofing, Tampering, Repudiation, Information Disclosure, Denial of Service, and Elevation of Privilege across trust boundaries, aligned with OWASP Top 10 / ASVS / API Security.
3. **Static & Secret Verification:** Run authorized SAST (Semgrep, Bandit, Ruff) and secret scanners (Gitleaks); triage findings by exploitability and reachability rather than raw CVSS alone.
4. **Authorized Dynamic Testing:** Only after explicit user approval on a non-production target, run bounded DAST (OWASP ZAP, Nuclei).
5. **Security Regression Tests:** Add an automated regression test for every remediated vulnerability and document suppression rationale/expiry for verified false positives.
