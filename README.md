# claude-changelog

A Claude Code plugin that surfaces recent releases and highlights what's relevant to your project.

Two components:

- **SessionStart hook** — nudges you when new releases exist (zero tokens, pure shell)
- **`/changelog` skill** — on-demand analysis that scans your config and explains WHY each change matters to you

## Install

```bash
git clone https://github.com/jonathanmajor/claude-changelog.git
cd claude-changelog
./setup.sh
```

Restart Claude Code to pick up changes.

## Usage

The hook runs automatically on session start. If new releases exist, you'll see:

> 3 new Claude Code release(s) since v2.1.78 (latest: v2.1.81) — run /changelog for details

Then run `/changelog` to see the full breakdown, personalized to your project:

```
## Claude Code Changelog (v2.1.78 → v2.1.81)

### Relevant to this project
- **v2.1.81**: Added `--bare` flag for scripted `-p` calls
  → You use PostToolUse hooks
- **v2.1.80**: Added `rate_limits` field to statusline scripts
  → You have a custom statusline configured

### Other changes
- **v2.1.81**: Fixed concurrent OAuth token refresh
- **v2.1.80**: Fixed `--resume` dropping parallel tool results
```

## How it works

**Hook** (`hooks/changelog-check.sh`):
- Fetches `https://code.claude.com/docs/en/changelog/rss.xml` via curl (3s timeout)
- Compares latest version against `~/.claude/changelog-last-seen`
- Emits a one-line notification if new versions exist
- Fails silently offline — no noise

**Skill** (`skills/changelog/SKILL.md`):
- Fetches the RSS feed via WebFetch
- Scans your repo: file extensions, CLAUDE.md, settings.json, package manifests
- Classifies each changelog bullet as Relevant (with reason) or Other
- Updates `~/.claude/changelog-last-seen` after display

## Uninstall

```bash
./setup.sh --uninstall
```

Removes symlinks, state file, and the SessionStart hook entry from settings.json.

## Notes

- **`--bare` mode**: Running `claude -p --bare` skips all hooks, including the
  SessionStart changelog check. This is expected — `--bare` is designed for
  lightweight scripted calls with zero overhead.

## State

Single file: `~/.claude/changelog-last-seen` — contains the last version you were shown (e.g., `2.1.81`).

## License

MIT
