# claude-changelog

Claude Code plugin that surfaces recent releases and highlights what's relevant to the user's project.

## Structure

```
hooks/changelog-check.sh   — SessionStart hook (pure shell, zero tokens)
skills/changelog/SKILL.md  — /changelog skill definition
setup.sh                    — Install/uninstall script (symlinks + settings.json wiring)
VERSION                     — Single source of truth for version number
```

## How it works

- **Hook**: Fetches RSS from `https://code.claude.com/docs/en/changelog/rss.xml`, compares against `~/.claude/changelog-last-seen`, emits a systemMessage JSON if new versions exist. Fails silently offline.
- **Skill**: Fetches the same RSS feed via WebFetch, scans the user's repo context (languages, config, hooks, plugins, MCP servers, package manifests), classifies each changelog bullet as Relevant or Other, then updates the last-seen file.

## State

Single file: `~/.claude/changelog-last-seen` — stores the last version shown (e.g., `2.1.81`).

## Installation target

Files are symlinked into `~/.claude/`:
- `~/.claude/changelog-check.sh` → `hooks/changelog-check.sh`
- `~/.claude/skills/changelog/` → `skills/changelog/`
- Hook entry added to `~/.claude/settings.json` under `hooks.SessionStart`

## Development notes

- `setup.sh` requires `jq` for automatic settings.json manipulation; falls back to manual instructions without it.
- The hook must exit 0 on any failure (network timeout, missing file, bad parse) — never block session start.
- VERSION and `SKILL.md` frontmatter version should stay in sync.
- Keep the skill's `allowed-tools` list minimal — only what the skill actually uses.
