---
name: repository-notes
description: What ibmas-confluent-docker-all-in-one is, what the factory can and cannot run for it, and the rules every agent follows here. Read before the first change or verdict.
---

# ibmas-confluent-docker-all-in-one in the factory

The repository is a public Docker Compose demo of Confluent Platform (KRaft, Schema Registry, Connect with Debezium and Datagen, Control Center, PostgreSQL, optional Flink SQL) with an insurance test data generator, plus a MkDocs site. You work in a fresh checkout inside a Linux container with no access to the owner's machine, services or credentials.

- Entry point: `bin/demo` (up, connector, flink, validate...). Read README.md and the docs site in `docs/` first.
- The factory has no Docker inside its sandbox: you cannot start the stack. Prove a change with the `docs` and `shell` commands and by reading the Compose files; say plainly in the pull request what was not run (`bin/demo up`, `bin/demo validate`).
- Docs are part of the product: a behaviour change updates the page in `docs/` that explains it, and a new page is added to the `mkdocs.yml` nav.
- **This repository is public.** Never write an internal hostname, an employer-internal URL, a work e-mail address, a real customer's or colleague's name, a token, or anything copied from a real system. Examples use `example.com` and fictional names.
- The engine pushes and opens the pull request: never push, never change `.github/workflows/`, never commit `.venv/`, `node_modules/` or build output.
