#!/bin/bash
# Claude Code changelog check — SessionStart hook
# Checks RSS feed for new releases, emits systemMessage if updates exist.
# Zero tokens. Fails silently on any error.

set -euo pipefail

LAST_SEEN_FILE="$HOME/.claude/changelog-last-seen"
RSS_URL="https://code.claude.com/docs/en/changelog/rss.xml"
MAX_FRESH=3
MAX_STALE=5

# Fetch RSS feed (3s timeout, silent failure)
RSS=$(curl -s --max-time 3 "$RSS_URL" 2>/dev/null) || exit 0
[ -z "$RSS" ] && exit 0

# Extract version numbers from <title><![CDATA[X.Y.Z]]></title>
# Skip the first <title> (feed title, not a version)
VERSIONS=$(echo "$RSS" | grep -o '<title><!\[CDATA\[[0-9][0-9.]*\]\]></title>' | sed 's/<title><!\[CDATA\[//;s/\]\]><\/title>//' || true)
[ -z "$VERSIONS" ] && exit 0

LATEST=$(echo "$VERSIONS" | head -1)

# Read last-seen version
if [ -f "$LAST_SEEN_FILE" ]; then
  LAST_SEEN=$(cat "$LAST_SEEN_FILE" 2>/dev/null | tr -d '[:space:]')
else
  LAST_SEEN=""
fi

# If up to date, exit silently
[ "$LATEST" = "$LAST_SEEN" ] && exit 0

# Count new versions by walking feed top-down until we hit last-seen
NEW_COUNT=0
FOUND_LAST_SEEN=false
while IFS= read -r ver; do
  if [ -n "$LAST_SEEN" ] && [ "$ver" = "$LAST_SEEN" ]; then
    FOUND_LAST_SEEN=true
    break
  fi
  NEW_COUNT=$((NEW_COUNT + 1))
done <<< "$VERSIONS"

# Apply caps
if [ -z "$LAST_SEEN" ]; then
  # Fresh install — cap at MAX_FRESH
  [ "$NEW_COUNT" -gt "$MAX_FRESH" ] && NEW_COUNT=$MAX_FRESH
  echo "{\"systemMessage\": \"$NEW_COUNT+ recent Claude Code release(s) (latest: v$LATEST) — run /changelog for details\"}"
elif [ "$FOUND_LAST_SEEN" = false ]; then
  # Stale last-seen (not in feed) — cap at MAX_STALE
  [ "$NEW_COUNT" -gt "$MAX_STALE" ] && NEW_COUNT=$MAX_STALE
  echo "{\"systemMessage\": \"$NEW_COUNT+ new Claude Code release(s) since v$LAST_SEEN (latest: v$LATEST) — run /changelog for details\"}"
else
  # Normal case
  echo "{\"systemMessage\": \"$NEW_COUNT new Claude Code release(s) since v$LAST_SEEN (latest: v$LATEST) — run /changelog for details\"}"
fi
