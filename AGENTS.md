# Working on MacToolbox

Read [INTENT.md](INTENT.md) for product decisions. Keep all UI, code comments, file suffixes, and documentation in US English. The action name is `MacToolbox Transform`.

- `MacToolbox/` contains the menu bar, catalog, update client, Transform panel, and sandbox folder grants.
- `TransformAction/` owns Finder activation and the URL handoff to the app.
- `TransformCore/` owns Image I/O, sizing, and file naming.
- `TransformTests/` creates its own test images.

Run `./build.sh test` and check [the Finder scenarios](docs/testing.md) for integration changes.
Shared project skills live under `.agents/skills/` and are linked from `.claude/skills/` and `.codex/skills/`.
