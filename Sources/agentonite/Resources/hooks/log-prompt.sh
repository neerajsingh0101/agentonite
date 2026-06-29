#!/usr/bin/env bash
# agentonite — UserPromptSubmit hook.
# Records every prompt: one date-bucketed file (canonical) + a per-session rollup.
set -uo pipefail
trap 'exit 0' ERR        # logging must never block or disturb the prompt
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"   # ensure jq is found
source "$HOME/.claude/hooks/agentonite.env"            # provides AGENTONITE_ROOT
ROOT="$AGENTONITE_ROOT"

payload="$(cat)"
sid=$(printf '%s' "$payload" | jq -r '.session_id')
cwd=$(printf '%s' "$payload" | jq -r '.cwd')
prompt=$(printf '%s' "$payload" | jq -r '.prompt')

day=$(date +%Y-%m-%d)
now=$(date +%Y-%m-%dT%H-%M-%S)
short=${sid:0:8}

mkdir -p "$ROOT/prompts/$day" "$ROOT/sessions/$sid"

# 0) If this session started before agentonite was installed, SessionStart never
#    fired, so there's no meta.json. Create a minimal one from this prompt's
#    payload (we have session_id and cwd) so the app shows the session and can
#    restore it. A later SessionStart will overwrite this with fuller data.
meta="$ROOT/sessions/$sid/meta.json"
if [[ ! -f "$meta" ]]; then
  printf '%s' "$payload" | jq \
    --arg started "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg pane "${WEZTERM_PANE:-}" \
    '{id: .session_id, cwd: .cwd, model: null, started_at: $started, pane: $pane}' \
    > "$meta"
fi

# 1) Canonical per-prompt file. First line = session id (by spec).
file="$ROOT/prompts/$day/${now}_${short}.md"
{
  printf '%s\n' "$sid"
  printf 'cwd: %s\n' "$cwd"
  printf 'pane: %s\n' "${WEZTERM_PANE:-}"
  printf -- '---\n'
  printf '%s\n' "$prompt"
} > "$file"

# 2) Per-session rollup (powers the session view). jq handles escaping.
printf '%s' "$payload" | jq -c --arg ts "$now" '{ts: $ts, prompt: .prompt}' \
  >> "$ROOT/sessions/$sid/prompts.jsonl"

exit 0
