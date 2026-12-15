# Reuse Discovery & Multi-Ecosystem Heuristics

This policy defines lightweight, deterministic, PowerShell 5.1-compatible heuristics for discovering reusable assets across languages and frameworks without requiring native AST/LSP binaries.

## 1. Discovery Pipeline

1. **File Foundation:** Load file paths from `.engineering/memory-index.json` when present (excluding deleted entries and binaries/secrets already filtered by `Update-EngineeringIndex.ps1`). If `.engineering/memory-index.json` is absent, scan the target directory read-only with the same exclusion rules (`.git`, `.gravitas`, `.engineering`, `node_modules`, `dist`, `build`, binaries, secrets).
2. **Project Memory Check:** Read `.engineering/reusable-assets.md` (canonical) or `.engineering/REUSABLE_ASSETS.md` (legacy fallback) read-only if present.
3. **Manifest Inspection:** Parse dependency manifests (`package.json`, `pyproject.toml`, `requirements.txt`, `pom.xml`, `build.gradle`, `go.mod`, `Cargo.toml`) to surface already-installed packages before recommending new dependencies.
4. **Bounded Content Scan:** Match query tokens and ecosystem export patterns against indexed text files, pairing matched files with their corresponding test files (`*.test.*`, `*.spec.*`, `validate-*.ps1`, `test_*.py`, `*_test.go`).
5. **Top-K Cap:** Return at most `-TopK` ranked candidates (default `10`) with deterministic tie-breaking (descending score, then ordinal ascending path).

> **Architecture Note:** `.engineering/memory-index.json` is a file-level index (`sha256`, `size_bytes`, `extension`, `status`, `last_indexed`), not a symbol-level AST index. All symbol/export hints are extracted on-demand via bounded text matching and must be verified with `read_file` before committing to `REUSE` or `EXTEND`.

## 2. Ecosystem Discovery Heuristics

| Category | Ecosystems / Files | Target Patterns & Signals |
|---|---|---|
| **Frontend** | React, Next.js, TypeScript, JavaScript, Vue, Angular, CSS, Tailwind (`*.tsx`, `*.jsx`, `*.ts`, `*.js`, `*.vue`, `*.css`, `*.scss`) | `export (default )?(function\|const\|class) [A-Z]\w*`, `use[A-Z]\w*` hooks, `createContext`, `tailwind.config.*`, CSS custom properties (`--[a-z0-9-]+:`), `tokens.*`, `theme.*` |
| **Backend** | Node.js, Express, NestJS, Java, Spring Boot, Python, FastAPI, Go (`*.ts`, `*.js`, `*.java`, `*.py`, `*.go`, `*.ps1`) | `@Controller`, `@RestController`, `@Service`, `@Injectable`, `@app\.(get\|post\|put\|delete)`, `router\.(get\|post\|put\|delete)`, `http\.HandleFunc`, `*Service`, `*Middleware`, `function [A-Z][a-z]+-[A-Z]\w*` |
| **Data** | PostgreSQL, MySQL, MongoDB, Redis, SQL, ORMs (`schema.prisma`, `*.sql`, `migrations/*`, `*model*`, `*entity*`, `*repo*`) | `CREATE TABLE`, `model \w+`, `@Entity`, `class \w+\(Base\)`, `mongoose\.Schema`, Redis/cache wrapper modules |
| **Infrastructure** | Docker, Kubernetes, Terraform, GitHub Actions, Jenkins, AWS (`Dockerfile*`, `docker-compose*.yml`, `*.tf`, `k8s/*`, `.github/workflows/*.yml`, `Jenkinsfile`) | `resource "`, `module "`, `FROM `, `jobs:`, `kind: (Deployment\|Service\|Ingress)` |
| **General & Shared** | Utilities, validators, auth/RBAC, logging, error handling, config loaders, test helpers | `zod`, `joi`, `pydantic`, `jakarta.validation`, `validate*`, `format*`, `parse*`, `logger*`, `auth*`, `config*` |
| **Dependencies** | `package.json`, `pyproject.toml`, `requirements.txt`, `pom.xml`, `build.gradle`, `go.mod`, `Cargo.toml` | Direct `dependencies` / `devDependencies` / `[project.dependencies]` / `require` blocks |

## 3. Globally Installed Skills Check

Before authoring a new skill or utility in a project, inspect globally installed Antigravity skills (`~/.agents/skills/`, e.g., `ui-ux-pro-max`, `ui-styling`, `design-system`, `banner-design`, `slides`) and project skills (`.agents/skills/`). Reference existing global skills rather than duplicating them inside the repository.

## 4. Incremental Refresh & Rename/Delete Hygiene

- When files are added, modified, renamed, or deleted in a repository, run `scripts/memory-tools/Update-EngineeringIndex.ps1` to update `.engineering/memory-index.json` transactionally.
- `Find-ReusableAssets.ps1` skips any index entry whose `status` is `deleted` or whose file no longer exists on disk, ensuring renamed or deleted paths never appear as stale reuse candidates.
