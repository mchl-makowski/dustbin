# CLAUDE.md

## Repository layout

A public catch-all for templates, scripts and snippets that don't belong in any other repo. Each item lives in its own top-level directory and is self-contained: nothing is shared between directories and there is no root-level project. A directory with code carries its own tooling (for Python: `pyproject.toml`, `.python-version`, managed with `uv`).

Each directory has a `README.md` stating what the item is and how to use it.

## Rules

- PUBLIC repo: never commit secrets, credentials, client data or anything tied to a specific employer or customer.
- Add an item as a new top-level directory with a short kebab-case name.
