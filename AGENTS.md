# Working on MacToolbox

Read [INTENT.md](INTENT.md) for product decisions. Keep all UI, code comments, file suffixes, and documentation in US English. The action name is `MacToolbox Transform`.

- `MacToolbox/` contains the menu bar, catalog, update client, Transform panel, and sandbox folder grants.
- `TransformAction/` owns Finder activation and the URL handoff to the app.
- `TransformCore/` owns Image I/O, sizing, and file naming.
- `TransformTests/` creates its own test images.

Run `./build.sh test` and check [the Finder scenarios](docs/testing.md) for integration changes.
Codex reads project skills directly from `.agents/skills/`. Claude uses the `.claude/skills/` symlink to the same directory.

## Issues, pull requests and the board

Use the [`project-board`](.agents/skills/project-board/SKILL.md) skill when work
is asked for, found, started, blocked, handed over or finished. It has the
format of issues and pull requests, the labels and the cards on the board named
in `.github/board`. Merge only when the owner says so explicitly.

## Commits

Use Conventional Commits in US English. Start each subject with a type and an optional scope, such as `feat(finder): support multiple images`. Group changes by logical purpose and commit each group separately.

## Public writing

Write GitHub descriptions, README copy, release notes, update titles, and in-app text for the person using MacToolbox. Keep the repository description focused on the whole product. Transform is one tool.

- Describe what users can do, what changed for them, or what they need to do next. Use the exact labels shown in the app.
- Keep design explorations, internal names, decision history, agent instructions, build logs, and development conversations out of public copy and screenshots. Commit only shipping artwork.
- Keep signing, notarization, packaging, CI, and maintenance details in the relevant scripts and maintainer guides. Include a technical detail in public copy only when it changes a user action or explains a limitation they will encounter.
- For each release, write a short, version-specific file in `docs/releases/vX.Y.Z.md`. Skip boilerplate, commit summaries, and repeated installation instructions. Review the rendered release and update title after publication.
- Before pushing, read the public-facing diff as a user and remove anything that only explains how the project was built. Run `scripts/lint.sh`.
