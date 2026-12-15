---
name: ai-rag-architecture
description: >-
  Use when designing, evaluating, or troubleshooting Retrieval-Augmented Generation
  (RAG) pipelines, chunking, embeddings, hybrid search, reranking, and grounding.
---

# AI RAG Architecture

Design production-grade Retrieval-Augmented Generation (RAG) systems with measurable retrieval quality, grounded citations, and strict tenant/security boundaries.

> **Boundary Note:** For *repository context loading* inside Antigravity, use `.engineering/` deterministic Tier 0–4 retrieval (`context-retrieval`) without vector databases. Use this skill when building **application-level RAG** for user/product workloads.

## Architecture Lifecycle

1. **Ingestion & Chunking:**
   - Parse source formats cleanly (preserve headings, tables, and code blocks).
   - Prefer structure-aware / semantic chunking (e.g., 300–800 tokens with 10–15% overlap) over naive fixed-character slicing.
   - Attach rich metadata (`source_id`, `tenant_id`, `acl_groups`, `updated_at`, `section_path`) at chunk time for pre-filtering and citations.
2. **Hybrid Retrieval & Reranking:**
   - Combine dense vector similarity with sparse lexical/BM25 search (Reciprocal Rank Fusion or weighted score fusion) to handle both semantic queries and exact identifiers/SKUs.
   - Apply a cross-encoder or LLM reranker on top-N candidates (e.g., `N=20..50 -> top-K=5..8`) before generation.
   - Enforce **pre-retrieval ACL/tenant metadata filtering**—never filter unauthorized chunks post-generation.
3. **Grounded Generation & Citations:**
   - Instruct the model to answer *only* from retrieved context, cite chunk IDs/sources, and explicitly abstain when evidence is insufficient.
4. **Evaluation & Observability:**
   - Measure retrieval (`Recall@K`, `MRR`, `NDCG`) separately from generation (`Faithfulness`, `Answer Relevance`, `Hallucination Rate`) using a versioned golden evaluation dataset.
   - Log retrieved chunk IDs, latency, and token usage per query for regression tracking.
