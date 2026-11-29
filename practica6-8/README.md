# Practice 6, 7 & 8 — Normalization, Relational Algebra & Containerized Deployment

## Quick Start (Single Command)

From the `practica6-8/` directory on a freshly cloned repository, run:

```bash
docker compose up --abort-on-container-exit
```

### Expected Output
1. **`db` (`postgres:16-alpine`)** loads `.env.example`, initializes the clean schema (`esquema.sql`), applies migrations `001` through `005` (domains, foreign keys, roles, seed data, and BCNF normalization into `CODIGO_POSTAL` and `CATALOGO_MODELO`), and persists data in the `pgdata_practica6_8` volume.
2. **`runner`** connects using the non-privileged test role (`app_seguros`), executes all 13 relational algebra queries from `consultas/ejecutar-consultas.sql` displaying each domain question, relational algebra expression, and result table in order, regenerates `relax/grupo.txt`, and exits with code `0` (`>>> PROCESO COMPLETADO SIN ERRORES.`).

---

## Repository Structure (`practica6-8/`)

- `normalizacion.md` — Informal design guidelines, functional dependencies ($F$), candidate keys, minimal cover ($F_c$), and BCNF lossless/dependency-preserving decomposition proofs.
- `almacen-y-formas-normales.md` — Normal form and transitive dependency analysis of the assigned star-schema warehouse (`DWSismos`).
- `algebra.md` — 13 relational algebra queries covering all operators ($\sigma, \pi, \cup, -, \cap, \times, \bowtie, \bowtie_\theta, \ltimes, \gamma, \div$) with RelaX trees and SQL equivalents, plus 3 queries for `DWSismos`.
- `migraciones/` — Numbered idempotent migrations (`004-normalizacion.sql`, `005-datos-relaciones.sql`).
- `relax/` — Automated RelaX group exporter (`exportar-grupo.py`) and generated group file (`grupo.txt`).
- `consultas/` — Automated SQL verification script (`ejecutar-consultas.sql`).
- `integrantes/` — Individual signed deliverables with 3 additional queries and decomposition explanations.
- `evidencias/` — RelaX execution screenshots (trees and result tables).

---

## Generative AI Disclosure

Generative AI tools (Google Gemini) were used as a technical assistant to structure relational algebra syntax for RelaX, draft SQL migration templates, and verify Docker Compose orchestration scripts. All functional dependencies, business rules, database executions, and screenshots were validated directly by the team.

---

## Clean-Clone Verification Log (Peer Check)

> *To be filled by another team member after cloning into a fresh directory and running the single command above:*

- **Verified by:** *(Teammate Name)*
- **Date:** *(YYYY-MM-DD)*
- **Commit SHA:** *(git rev-parse --short HEAD)*
- **Result:** Container started cleanly, all 13 queries executed without errors, and `relax/grupo.txt` was regenerated.