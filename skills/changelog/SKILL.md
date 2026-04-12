---
name: changelog
version: 0.2.0
description: |
  Show recent Claude Code releases and highlight what's relevant to your
  current project. Scans your hooks, plugins, MCP servers, languages, and
  config to explain WHY each change matters to you.
  Use when asked to "show changelog", "what's new in claude code",
  "recent updates", or "changelog".
effort: low
allowed-tools:
  - WebFetch
  - Read
  - Glob
  - Write
---

# /changelog

Show recent Claude Code releases, personalized to your project.

## Step 1: Fetch RSS feed and last-seen version (parallel)

Run these two calls in parallel — they are independent:

1. **WebFetch** `https://code.claude.com/docs/en/changelog/rss.xml` — extract every
   version entry: version number (from the title), publication date, and every bullet
   point from the content. Collect as a list, newest first.
2. **Read** `$HOME/.claude/changelog-last-seen` — if the file doesn't exist or is
   empty, treat `LAST_SEEN` as empty. Otherwise, trim whitespace to get the version.

If WebFetch fails (network error, non-200 status, unparseable response), tell the
user: "Couldn't reach the changelog feed — try again later." and stop.

## Step 2: Determine scope

Using the feed entries and `LAST_SEEN` from Step 1:

- If `LAST_SEEN` is a version found in the feed: show all versions newer than it.
- If `LAST_SEEN` is set but NOT found in the feed (stale): show the 5 most recent
  versions and note "Your last-seen version (v{LAST_SEEN}) is no longer in the feed —
  showing the 5 most recent releases."
- If `LAST_SEEN` is empty (fresh install): show the 3 most recent versions.
- If the latest version in the feed equals `LAST_SEEN`: tell the user "You're up to
  date on v{LAST_SEEN}." Then offer: "Want me to re-show the latest release anyway?"
  If yes, show the latest 1 entry. If no, stop.

## Step 3: Scan repo context

**If run outside a git repo** (no `.git` directory in any parent): skip this step
entirely. Show the changelog without relevance grouping and note: "Run /changelog
inside a project for personalized relevance highlighting."

Gather signals about the user's project. Run all of the following in parallel — skip
anything that doesn't exist:

1. **Languages in use** — Glob for `**/*.py`, `**/*.ts`, `**/*.tsx`, `**/*.js`,
   `**/*.go`, `**/*.rs`, `**/*.java`, `**/*.rb`, `**/*.swift`, `**/*.kt`,
   `**/*.c`, `**/*.cpp`, `**/*.cs`, `**/*.php`, `**/*.dart`
   (limit to first 5 matches per pattern to detect presence, not enumerate all files).

2. **Project CLAUDE.md** — read `CLAUDE.md` in the current working directory.
   Look for mentioned tools, conventions, frameworks, and workflow patterns.

3. **Claude Code config** — read these if they exist:
   - `$HOME/.claude/settings.json`
   - `$HOME/.claude/settings.local.json`
   - `.claude/settings.json` (project-level)
   - `.claude/settings.local.json` (project-level)

   Note: hooks configured, plugins enabled, MCP servers registered, permissions
   auto-allowed.

4. **Package manifests** — read `package.json`, `pyproject.toml`, `go.mod`,
   `Cargo.toml`, `Gemfile`, `Package.swift`, `pubspec.yaml` if they exist.
   Note key dependencies.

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
- Mentions "permissions" → relevant if user has custom permissions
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

After successfully displaying the changelog, use the Write tool to write the latest
version string to `$HOME/.claude/changelog-last-seen`. The file should contain only
the version number (e.g., `2.1.81`) with no prefix or extra text.

**Do NOT update last-seen if:**
- WebFetch failed (Step 1 error)
- The user was already up to date and declined to re-show
