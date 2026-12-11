# Practices 9–12: Relational Calculus, SQL Queries, Triggers, Stored Procedures & CI/CD

![CI Practica 9-12](https://github.com/A7LAS-1/SEGUNDA_ENTREGA_PROYECTO/actions/workflows/ci-practica9-12.yml/badge.svg)

## Quick Start (Single-Command Execution)

Run the complete database rebuild, all Part 3 queries, and Part 4 automated assertions on a clean environment with a single unattended command:

```bash
docker compose -f practica9-12/compose.yaml up --abort-on-container-exit --exit-code-from runner
```

To tear down the containers and volumes afterward:

```bash
docker compose -f practica9-12/compose.yaml down -v
```

---

## Repository Contents (`practica9-12/`)

* **Part 1 — Relational Calculus:** [`calculo.md`](calculo.md) (TRC expressions in RelaX, DRC comparison, and 3-language division query).
* **Part 2 — Database Rebuild, Views, Portability & Batch Transactions:** [`portabilidad.md`](portabilidad.md), [`sql/006-vistas-indices.sql`](sql/006-vistas-indices.sql).
* **Part 3 — SQL Queries, `universidad_avanzada` Questionnaire, Performance & Data Warehouse:**
  * [`consultas.md`](consultas.md) & [`consultas/`](consultas/) (27 domain queries on `seguros_db`).
  * [`cuestionario-21-40.sql`](cuestionario-21-40.sql) & [`cuestionario-21-40.md`](cuestionario-21-40.md) (tie-safe queries 21–40 on `universidad_avanzada`).
  * [`rendimiento.md`](rendimiento.md) (`EXPLAIN ANALYZE` benchmarks with $\ge 100,000$ rows).
  * [`almacen.md`](almacen.md) & [`consultas/almacen_sismos.sql`](consultas/almacen_sismos.sql) (OLAP window queries on DWSismos).
* **Part 4 — Triggers, Stored Procedures & Permissions:**
  * [`disparadores.md`](disparadores.md) & [`sql/007-disparadores.sql`](sql/007-disparadores.sql)
  * [`procedimientos.md`](procedimientos.md) & [`sql/008-procedimientos-permisos.sql`](sql/008-procedimientos-permisos.sql)
  * [`sql/009-pruebas-parte4.sql`](sql/009-pruebas-parte4.sql) & [`sql/010-universidad-triggers.sql`](sql/010-universidad-triggers.sql)
* **Part 5 — Containerization & Continuous Integration:** [`.github/workflows/ci-practica9-12.yml`](../.github/workflows/ci-practica9-12.yml), [`compose.yaml`](compose.yaml), [`scripts/run_all.sh`](scripts/run_all.sh).
* **Individual Contributions:** [`integrantes/joshua.md`](integrantes/joshua.md), [`integrantes/antonio.md`](integrantes/antonio.md), [`integrantes/liam.md`](integrantes/liam.md).

---

## Generative AI Usage Declaration

In accordance with course guidelines, generative AI tools (Google Gemini) were used as a technical assistant to structure Markdown documentation, verify SQL syntax portability between PostgreSQL 16 and MySQL/MariaDB, and draft automated PL/pgSQL assertion blocks. All relational calculus expressions, SQL queries, execution outputs, and database schemas were executed, verified, and validated directly by the team members against our PostgreSQL 16 container instances.
