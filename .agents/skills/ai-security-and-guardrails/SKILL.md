---
name: ai-security-and-guardrails
description: >-
  Use when designing or auditing LLM/AI applications, RAG pipelines, or agentic
  tool integrations for prompt injection, data leakage, tool abuse, and guardrails.
---

# AI Security & Guardrails

Defense-in-depth security controls for LLM applications, RAG systems, and MCP/tool-using agents, aligned with OWASP Top 10 for LLM Applications.

## Core Threat Model & Controls

1. **Prompt Injection (Direct & Indirect):**
   - Treat all user input, retrieved RAG documents, web fetches, and third-party payloads as **untrusted data**, never executable instructions.
   - Separate system instructions from untrusted content with explicit structural delimiters and privilege boundaries.
   - Never rely solely on system-prompt wording ("ignore previous instructions") as a security boundary.
2. **Tool & MCP Execution Safety:**
   - Apply **least privilege** to all tools/MCP servers: read-only by default, scoped to explicit paths/schemas, and no ambient admin credentials.
   - Require deterministic human/policy confirmation gates before destructive, financial, external-network, or state-mutating tool calls.
   - Validate all tool arguments against strict schemas (type, enum, path containment, allowlists) before execution.
3. **RAG & Data Protection:**
   - Enforce tenant/ACL isolation at the retrieval query layer to prevent cross-tenant data leakage.
   - Scan and sanitize ingested documents for hidden injection payloads or PII/secrets before indexing.
4. **Output Handling & Secret Hygiene:**
   - Treat LLM outputs as untrusted: encode/escape before rendering in HTML/SQL/shell contexts (prevent XSS, SQLi, command injection).
   - Redact API keys, tokens, and PII in prompts, tool outputs, and telemetry logs.
5. **Verification:**
   - Maintain an adversarial test suite covering direct/indirect injection, jailbreaks, cross-tenant retrieval probes, and schema-bypass attempts.
