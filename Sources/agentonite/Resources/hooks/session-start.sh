#!/usr/bin/env bash
# agentonite — SessionStart hook.
# Creates/refreshes the session folder and meta.json. Re-captures the WezTerm
# pane on every start (a resumed session lives in a new tab).
set -uo pipefail
trap 'exit 0' ERR        # never disturb session startup
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
source "$HOME/.claude/hooks/agentonite.env"            # provides AGENTONITE_ROOT
ROOT="$AGENTONITE_ROOT"

payload="$(cat)"
sid=$(printf '%s' "$payload" | jq -r '.session_id')
sdir="$ROOT/sessions/$sid"
mkdir -p "$sdir"

# Preserve the original start time if we've seen this session before.
started="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
if [[ -f "$sdir/meta.json" ]]; then
  existing=$(jq -r '.started_at // empty' "$sdir/meta.json" 2>/dev/null || true)
  [[ -n "$existing" ]] && started="$existing"
fi

printf '%s' "$payload" | jq \
  --arg started "$started" \
  --arg pane "${WEZTERM_PANE:-}" \
  '{id: .session_id, cwd: .cwd, model: (.model // null), started_at: $started, pane: $pane}' \
  > "$sdir/meta.json"

exit 0
