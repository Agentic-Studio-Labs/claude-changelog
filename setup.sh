#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DIR="$CLAUDE_DIR/skills"
HOOK_NAME="changelog-check.sh"
HOOK_DEST="$CLAUDE_DIR/$HOOK_NAME"
SKILL_DEST="$SKILLS_DIR/changelog"
SETTINGS="$CLAUDE_DIR/settings.json"

# --- Uninstall mode ---
if [ "${1:-}" = "--uninstall" ]; then
  HOOK_CMD="$HOOK_DEST"
  echo "Uninstalling claude-changelog..."

  # Remove symlinks
  rm -f "$SKILL_DEST" "$HOOK_DEST"
  echo "  Removed skill and hook symlinks"

  # Remove state file
  rm -f "$CLAUDE_DIR/changelog-last-seen"
  echo "  Removed state file"

  # Remove hook from settings.json
  if command -v jq &>/dev/null && [ -f "$SETTINGS" ]; then
    UPDATED=$(jq --arg cmd "$HOOK_CMD" '
      if .hooks.SessionStart then
        .hooks.SessionStart |= map(
          .hooks |= map(select(.command != $cmd)) |
          select(.hooks | length > 0)
        ) |
        if .hooks.SessionStart | length == 0 then del(.hooks.SessionStart) else . end
      else . end
    ' "$SETTINGS") || { echo "  Error: jq failed — settings.json unchanged"; exit 1; }
    [ -n "$UPDATED" ] || { echo "  Error: jq returned empty — settings.json unchanged"; exit 1; }
    printf '%s\n' "$UPDATED" > "$SETTINGS"
    echo "  Removed SessionStart hook from settings.json"
  else
    echo "  Warning: remove the SessionStart hook entry from $SETTINGS manually"
  fi

  echo ""
  echo "Uninstalled. Restart Claude Code to pick up changes."
  exit 0
fi

echo "Installing claude-changelog..."
echo "Source: $SCRIPT_DIR"
echo ""

# --- Symlink skill ---
mkdir -p "$SKILLS_DIR"
if [ -L "$SKILL_DEST" ] || [ -d "$SKILL_DEST" ]; then
  rm -rf "$SKILL_DEST"
fi
ln -s "$SCRIPT_DIR/skills/changelog" "$SKILL_DEST"
echo "  Linked skill: $SKILL_DEST -> $SCRIPT_DIR/skills/changelog"

# --- Symlink hook ---
if [ -L "$HOOK_DEST" ] || [ -f "$HOOK_DEST" ]; then
  rm -f "$HOOK_DEST"
fi
ln -s "$SCRIPT_DIR/hooks/$HOOK_NAME" "$HOOK_DEST"
chmod +x "$SCRIPT_DIR/hooks/$HOOK_NAME"
echo "  Linked hook: $HOOK_DEST -> $SCRIPT_DIR/hooks/$HOOK_NAME"

# --- Wire SessionStart hook into settings.json ---
HOOK_CMD="$HOOK_DEST"
HOOK_JSON="{\"hooks\":[{\"type\":\"command\",\"command\":\"$HOOK_CMD\",\"statusMessage\":\"Checking for Claude Code updates...\"}]}"

if command -v jq &>/dev/null; then
  if [ -f "$SETTINGS" ]; then
    # Check if our hook is already present
    if jq -e --arg cmd "$HOOK_CMD" '
      .hooks.SessionStart // [] | map(.hooks // [] | map(select(.command == $cmd))) | flatten | length > 0
    ' "$SETTINGS" >/dev/null 2>&1; then
      echo "  Hook already present in settings.json — skipping"
    else
      # Append our hook to SessionStart array (create if missing)
      UPDATED=$(jq --argjson hook "$HOOK_JSON" '
        .hooks //= {} |
        .hooks.SessionStart //= [] |
        .hooks.SessionStart += [$hook]
      ' "$SETTINGS") || { echo "  Error: jq failed — settings.json unchanged"; exit 1; }
      [ -n "$UPDATED" ] || { echo "  Error: jq returned empty — settings.json unchanged"; exit 1; }
      printf '%s\n' "$UPDATED" > "$SETTINGS"
      echo "  Added SessionStart hook to settings.json"
    fi
  else
    echo "  Warning: $SETTINGS not found — skipping hook wiring"
    echo "  Add this to your settings.json manually:"
    echo ""
    echo "  \"hooks\": {"
    echo "    \"SessionStart\": [$HOOK_JSON]"
    echo "  }"
  fi
else
  echo ""
  echo "  jq not found — cannot auto-wire hook into settings.json."
  echo "  Install jq (brew install jq) and re-run, or add manually:"
  echo ""
  echo "  Add to ~/.claude/settings.json under \"hooks\":"
  echo ""
  echo "  \"SessionStart\": ["
  echo "    {"
  echo "      \"hooks\": ["
  echo "        {"
  echo "          \"type\": \"command\","
  echo "          \"command\": \"$HOOK_CMD\","
  echo "          \"statusMessage\": \"Checking for Claude Code updates...\""
  echo "        }"
  echo "      ]"
  echo "    }"
  echo "  ]"
fi

echo ""
echo "Done. Restart Claude Code to pick up changes."
echo ""
echo "  /changelog    — show recent releases, personalized to your project"
echo "  Uninstall:    $SCRIPT_DIR/setup.sh --uninstall"
echo ""

