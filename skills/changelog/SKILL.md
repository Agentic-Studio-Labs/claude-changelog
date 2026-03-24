---
name: changelog
version: 0.1.0
description: |
  Show recent Claude Code releases and highlight what's relevant to your
  current project. Scans your hooks, plugins, MCP servers, languages, and
  config to explain WHY each change matters to you.
  Use when asked to "show changelog", "what's new in claude code",
  "recent updates", or "changelog".
allowed-tools:
  - WebFetch
  - Read
  - Glob
  - Write
---

# /changelog

Show recent Claude Code releases, personalized to your project.

## Step 1: Fetch the RSS feed

Use WebFetch to retrieve `https://code.claude.com/docs/en/changelog/rss.xml`.

Prompt: "Extract every version entry from this RSS feed. For each entry return:
the version number (from the title), the publication date, and every bullet
point from the content. Return as a structured list, newest first."

## Step 2: Determine scope

```bash
LAST_SEEN=""
[ -f "$HOME/.claude/changelog-last-seen" ] && LAST_SEEN=$(cat "$HOME/.claude/changelog-last-seen" 2>/dev/null | tr -d '[:space:]')
echo "LAST_SEEN=${LAST_SEEN:-none}"
```

- If `LAST_SEEN` is a version found in the feed: show all versions newer than it.
- If `LAST_SEEN` is set but NOT found in the feed (stale): show the 5 most recent
  versions and note "Your last-seen version (v{LAST_SEEN}) is no longer in the feed —
  showing the 5 most recent releases."
- If `LAST_SEEN` is empty (fresh install): show the 3 most recent versions.
- If the latest version in the feed equals `LAST_SEEN`: tell the user "You're up to
  date on v{LAST_SEEN}." Then offer: "Want me to re-show the latest release anyway?"
  If yes, show the latest 1 entry. If no, stop.

## Step 3: Scan repo context

Gather signals about the user's project. Read what's available — skip anything missing:

1. **Languages in use** — run Glob for `**/*.py`, `**/*.ts`, `**/*.tsx`, `**/*.js`,
   `**/*.go`, `**/*.rs`, `**/*.java`, `**/*.rb` (limit to first 5 matches per pattern
   to detect presence, not enumerate all files).

2. **Project CLAUDE.md** — read `CLAUDE.md` in the current working directory if it exists.
   Look for mentioned tools, conventions, frameworks, and workflow patterns.

3. **Global Claude Code config** — read `~/.claude/settings.json` and
   `~/.claude/settings.local.json` if they exist. Note:
   - Which hooks are configured (PostToolUse, PreCompact, SessionStart, etc.)
   - Which plugins are enabled
   - Which MCP servers are registered
   - Which permissions are auto-allowed

4. **Package manifests** — read `package.json`, `pyproject.toml`, `go.mod`,
   `Cargo.toml`, `Gemfile` if they exist. Note key dependencies.

**If run outside a git repo** (no `.git` directory in any parent): skip this step
entirely. Show the changelog without relevance grouping and note: "Run /changelog
inside a project for personalized relevance highlighting."

## Step 4: Classify each change

For each bullet point in each new version's changelog:

- Compare it against the repo context gathered in Step 3.
- Classify as **Relevant** or **Other**.
- For Relevant items, add a one-line reason explaining WHY it matters to this project.

Matching heuristics (use your judgment — these are guidelines, not rigid rules):
- Mentions "hooks" or specific hook types → relevant if user has hooks configured
- Mentions "plugins" or "marketplace" → relevant if user has plugins enabled
- Mentions "MCP" → relevant if user has MCP servers
- Mentions a language (Python, TypeScript, Go, etc.) → relevant if that language exists in the repo
- Mentions "permissions" → relevant if user has custom permissions in settings.local.json
- Mentions "statusline" → relevant if user has a statusline configured
- Mentions "skills" → relevant if user has skills installed
- Mentions "OAuth" or "auth" → generally relevant to everyone
- Mentions "performance", "memory", "context" → generally relevant to everyone
- Bug fixes for features the user doesn't use → Other

## Step 5: Output

Format the results as inline markdown:

```
## Claude Code Changelog (v{old} → v{new})

### Relevant to this project

**v2.1.81** (Mar 20, 2026)
- Added `--bare` flag for scripted `-p` calls
  → *You use hooks and plugins that run in scripted mode*

**v2.1.80** (Mar 19, 2026)
- Added `rate_limits` field to statusline scripts
  → *You have a custom statusline configured*

### Other changes

**v2.1.81** (Mar 20, 2026)
- Fixed multiple concurrent sessions requiring repeated re-authentication

**v2.1.80** (Mar 19, 2026)
- Fixed `--resume` dropping parallel tool results
```

If there are no Relevant items (e.g., running outside a repo), skip the grouping
and just show all changes in a flat list under "## Claude Code Changelog".

## Step 6: Update last-seen

After successfully displaying the changelog, write the latest version shown to the
state file:

```bash
echo "{LATEST_VERSION}" > "$HOME/.claude/changelog-last-seen"
```

Replace `{LATEST_VERSION}` with the actual latest version string (e.g., `2.1.81`).

**Do NOT update last-seen if:**
- WebFetch failed (Step 1 error)
- The user was already up to date and declined to re-show
