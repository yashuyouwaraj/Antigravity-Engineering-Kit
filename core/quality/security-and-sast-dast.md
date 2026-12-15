# Security & SAST/DAST

## 1. Secure Development Lifecycle (SDLC)

Security is integrated at every stage rather than bolted on before release:

1. **Design:** Threat modeling (STRIDE), least-privilege IAM, data classification, and trust-boundary mapping.
2. **Implementation:** Parameterized queries, output encoding, strict input validation, safe deserialization, and secret-free code.
3. **Verification:** Static analysis (SAST), secret scanning, dependency auditing (SCA), container/IaC checks, and authorized dynamic testing (DAST).
4. **Release & Operations:** Security regression tests, patch SLAs, and incident response readiness.

## 2. Threat Modeling & STRIDE

For new services, auth flows, or external boundaries, evaluate all six STRIDE categories:

- **Spoofing:** Authentication bypass, weak session/token validation, missing mTLS/webhook signatures.
- **Tampering:** Unsigned payloads, SQL/command injection, mass assignment, unvalidated deserialization.
- **Repudiation:** Missing audit logs for sensitive state changes or privilege escalations.
- **Information Disclosure:** Verbose stack traces, PII in logs, overly permissive CORS, leaked secrets.
- **Denial of Service:** Unbounded payloads, ReDoS, missing rate limits, N+1/resource exhaustion.
- **Elevation of Privilege:** Broken object-level authorization (BOLA/IDOR), missing RBAC/ABAC checks, container root execution.

## 3. OWASP Standards Alignment

- **OWASP Top 10 (Web):** Broken access control, cryptographic failures, injection, insecure design, security misconfiguration, vulnerable components, auth failures, software/data integrity failures, logging/monitoring failures, SSRF.
- **OWASP ASVS (Application Security Verification Standard):** Use Level 1 for baseline apps, Level 2 for apps handling sensitive data/PII, and Level 3 for high-assurance financial/healthcare/critical systems.
- **OWASP API Security Top 10:** Focus on BOLA, broken authentication, broken object property-level authorization, unrestricted resource consumption, SSRF, and unsafe API consumption (cross-reference `core/backend/cloud-containers-observability-and-security.md`).

## 4. SAST, DAST, IAST & Secret Scanning

| Technique | What It Analyzes | Strengths & Limits |
|---|---|---|
| **SAST** (Semgrep, Bandit, Ruff security rules, CodeQL) | Source code & ASTs without execution | Catches injection, unsafe APIs, crypto misuse early; higher false-positive rate on dataflow across services |
| **DAST** (OWASP ZAP, Nuclei) | Running application via HTTP/API | Catches runtime misconfigurations, headers, auth/CORS bugs, and exposed endpoints; requires running target |
| **IAST** | Instrumented runtime during functional tests | Combines code context with runtime requests; requires agent instrumentation |
| **Secret Scanning** (Gitleaks, TruffleHog) | Commits, configs, and source files for high-entropy/patterned credentials | Prevents credential leaks; never echo matched secret values in logs or reports |

## 5. Application, Container & Infrastructure Scanning Boundaries

- **Application:** Validate authN/authZ boundaries, TLS/crypto defaults, CSRF/CORS, and SSRF controls.
- **Containers & IaC:** Scan images for OS/library CVEs and non-root/capability misconfigurations (Trivy) and IaC templates for public buckets, wildcard IAM, and unencrypted storage (Checkov).
- **Boundary:** Static config presence (`trivy.yaml`, `.semgrep.yml`, `.gitleaks.toml`) is `STATIC_ONLY` evidence—never claim a scan passed without observed execution output.

## 6. Security Regression Tests, Severity & Triage

- **Security Regression Tests:** Every fixed vulnerability (IDOR, injection, auth bypass) must receive an automated regression test that fails if the flaw is reintroduced.
- **Severity Classification:** Prioritize by **exploitability + reachability + business impact** (CVSS + EPSS + KEV context), not raw CVSS alone.
- **False-Positive Triage:** Require reproducible evidence (reachable sink, untrusted source, missing sanitizer) before suppressing a finding; record suppression rationale and expiration date.

## 7. Authorized Testing Boundaries (Mandatory)

> [!CAUTION]
> **Active scanning (DAST, Nuclei, fuzzing, exploit verification) MUST NOT run without:**
> 1. **Explicit user authorization** for the specific target and scope.
> 2. **Confirmed non-production target** (local, staging, or dedicated sandbox).
> 3. **Bounded rate/scope limits** to prevent unintended disruption.
>
> Never run active scanners against production endpoints or third-party systems without written scope approval.
