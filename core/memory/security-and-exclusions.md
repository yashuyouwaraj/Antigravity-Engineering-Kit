# Security & Exclusion Policy for Project Memory

Project memory must never ingest, index, or expose secrets, credentials, private keys, or binary blobs.

## 1. Excluded Directories

Always skipped during indexing and context retrieval:
- `.git/`
- `.gravitas/` (owned by `gravitas-native`)
- `.engineering/` (prevent self-referential indexing loops)
- `node_modules/`, `.venv/`, `venv/`, `__pycache__/`
- `dist/`, `build/`, `bin/`, `obj/`, `out/`, `.next/`, `target/`

## 2. Excluded Secret, Credential & Private-Key Patterns

Files matching any of these filename patterns are **never** indexed:
- Environment files: `.env`, `.env.*` (e.g., `.env.local`, `.env.production`)
- Keys & certificates: `*.pem`, `*.key`, `*.pfx`, `*.p12`, `*.jks`, `*.kdbx`, `*.keystore`, `*.crt`
- SSH / identity keys: `id_rsa*`, `id_ed25519*`, `id_ecdsa*`, `id_dsa*`
- Credential files: `secrets.*`, `secret.*`, `credentials.*`, `credential.*`, `*.secret`, `*.secrets`
- Tool auth files: `.npmrc`, `.pypirc`, `.netrc`, `.dockercfg`

## 3. Content-Level Secret Rejection

Before indexing a text file, `Update-EngineeringIndex.ps1` scans for high-confidence secret signatures and excludes the file if matched:
- Google API keys (`AIza[0-9A-Za-z\-_]{20,}`)
- API / Stripe style keys (`sk-[0-9A-Za-z]{16,}`)
- GitHub tokens (`ghp_[0-9A-Za-z]{20,}`, `github_pat_[0-9A-Za-z_]{20,}`)
- Slack tokens (`xox[baprs]-[0-9A-Za-z-]{10,}`)
- Private key blocks (`-----BEGIN [A-Z ]*PRIVATE KEY-----`)

## 4. Binary & Oversized File Exclusions

- **Binary extensions:** `.exe`, `.dll`, `.so`, `.dylib`, `.pdb`, `.lib`, `.a`, `.o`, `.obj`, `.bin`, `.dat`, `.png`, `.jpg`, `.jpeg`, `.gif`, `.bmp`, `.ico`, `.webp`, `.pdf`, `.zip`, `.tar`, `.gz`, `.7z`, `.rar`, `.woff`, `.woff2`, `.ttf`, `.eot`, `.mp3`, `.mp4`, `.wav`, `.avi`, `.mov`, `.sqlite`, `.db`, `.nupkg`, `.whl`, `.pyc`, `.class`, `.jar`.
- **Null-byte check:** Any file containing `\0` in its first 4 KB is treated as binary and excluded.
- **Size cap:** Files larger than `MaxFileSizeKB` (default `512` KB) are skipped from content hashing/inspection.
