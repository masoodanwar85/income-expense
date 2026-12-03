# Project instructions
Read PROJECT-BRIEF.md and docs/project-standards/WORKFLOW.md before changing scope. The standards snapshot is dated 2026-12-04. Preserve the installed framework and examples.

Prefer codebase-memory graph tools for structural discovery when available. Confirm project/generation and check coverage for relied-on paths; fall back to source when tools are unavailable or coverage is incomplete.

Run `python3 tests/tracker/test_http.py` with the local ColdFusion server running at http://localhost:8500/bas/. Persistence uses MySQL through ColdFusion datasource `basDSN`. Run `python3 tests/tracker/test_database.py` for direct SQL persistence checks (test changes are rolled back). Do not reintroduce file storage. Do not introduce currency or statutory tax assumptions without documenting them.
