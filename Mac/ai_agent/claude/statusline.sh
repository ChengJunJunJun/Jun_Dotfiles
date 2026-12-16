#!/bin/bash
# Claude Code status line, Codex CLI style.
#   {model} {effort} {fast} · {cwd} · {branch} · {window} window · weekly {n}% left · {n} used · Fast on/off
# Reads the status JSON on stdin. Every segment is optional and degrades quietly.

input=$(cat)

# ---------------------------------------------------------------- parse -----
# Fields, in order, separated by US (0x1f) so empty values survive `read`:
#   model  effort  fast(1/0)  cwd  window_size  weekly_remaining  tokens_used
JQ_PROG='
def numonly: if type == "number" then . else null end;

(.model.display_name // .model.id // "" | tostring) as $model

| (.effort // null) as $e
| (if   ($e | type) == "object" then ($e.level // "")
   elif ($e | type) == "string" then $e
   else (.effort_level // .reasoning_effort // "") end | tostring) as $effort

| (.fast_mode // false) as $f
| (if ($f == true) or (($f | type) == "object" and ($f.enabled == true))
   then "1" else "0" end) as $fast

| (.workspace.current_dir // .cwd // "" | tostring) as $dir

| (.context_window // {}) as $cw
| ($cw.context_window_size | numonly) as $win

| ((.rate_limits.seven_day.used_percentage // .rate_limits.seven_day.used_percent)
    | numonly) as $used_pct
| (if $used_pct == null then ""
   else (100 - $used_pct)
        | (if . < 0 then 0 elif . > 100 then 100 else . end)
        | round | tostring
   end) as $weekly

| ($cw.total_input_tokens  | numonly) as $ti
| ($cw.total_output_tokens | numonly) as $to
| (if ($ti == null) and ($to == null) then ""
   else (($ti // 0) + ($to // 0)) | floor | tostring end) as $tokens

| [ $model, $effort, $fast, $dir,
    (if $win == null then "" else ($win | floor | tostring) end),
    $weekly, $tokens ]
| join("\u001f")
'

JQ=""
for cand in jq /opt/homebrew/bin/jq /usr/local/bin/jq /usr/bin/jq /opt/local/bin/jq; do
  if command -v "$cand" >/dev/null 2>&1; then JQ="$cand"; break; fi
done

parsed=""
if [ -n "$JQ" ]; then
  parsed=$(printf '%s' "$input" | "$JQ" -r "$JQ_PROG" 2>/dev/null)
fi

if [ -z "$parsed" ]; then
  # jq missing or unhappy: same extraction in python3.
  PY=""
  for cand in python3 /usr/bin/python3 /opt/homebrew/bin/python3 /usr/local/bin/python3; do
    if command -v "$cand" >/dev/null 2>&1; then PY="$cand"; break; fi
  done
  if [ -n "$PY" ]; then
    PY_PROG=$(cat <<'PY_EOF'
import json, sys

def dig(d, *keys):
    for k in keys:
        if not isinstance(d, dict):
            return None
        d = d.get(k)
    return d

def num(v):
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) else None

try:
    d = json.load(sys.stdin)
except Exception:
    d = {}
if not isinstance(d, dict):
    d = {}

model = dig(d, "model", "display_name") or dig(d, "model", "id") or ""

e = d.get("effort")
if isinstance(e, dict):
    effort = e.get("level") or ""
elif isinstance(e, str):
    effort = e
else:
    effort = d.get("effort_level") or d.get("reasoning_effort") or ""

f = d.get("fast_mode")
fast = "1" if (f is True or (isinstance(f, dict) and f.get("enabled") is True)) else "0"

cwd = dig(d, "workspace", "current_dir") or d.get("cwd") or ""

win = num(dig(d, "context_window", "context_window_size"))
win = str(int(win)) if win is not None else ""

up = num(dig(d, "rate_limits", "seven_day", "used_percentage"))
if up is None:
    up = num(dig(d, "rate_limits", "seven_day", "used_percent"))
weekly = "" if up is None else str(int(round(min(100, max(0, 100 - up)))))

ti = num(dig(d, "context_window", "total_input_tokens"))
to = num(dig(d, "context_window", "total_output_tokens"))
tokens = "" if (ti is None and to is None) else str(int((ti or 0) + (to or 0)))

sys.stdout.write("\x1f".join(str(x) for x in
                 [model, effort, fast, cwd, win, weekly, tokens]))
PY_EOF
)
    parsed=$(printf '%s' "$input" | "$PY" -c "$PY_PROG" 2>/dev/null)
  fi
fi

IFS=$'\x1f' read -r MODEL EFFORT FAST DIR WIN WEEKLY TOKENS <<< "$parsed"

[ -n "$DIR" ] || DIR="$PWD"

# ------------------------------------------------------------- helpers ------
# 200000 -> 200K   876000 -> 876K   1000000 -> 1M   19200 -> 19.2K   8500 -> 8.5K
compact() {
  local n="$1" div suf t w r
  case "$n" in ''|*[!0-9]*) return ;; esac
  if   [ "$n" -ge 1000000 ]; then div=1000000; suf=M
  elif [ "$n" -ge 1000    ]; then div=1000;    suf=K
  else printf '%s' "$n"; return; fi
  t=$(( (n * 10 + div / 2) / div ))
  w=$(( t / 10 )); r=$(( t % 10 ))
  if [ "$r" -eq 0 ]; then printf '%s%s' "$w" "$suf"
  else printf '%s.%s%s' "$w" "$r" "$suf"; fi
}

if [ -n "${NO_COLOR:-}" ]; then
  R=''; NEUTRAL=''; YELLOW=''; ORANGE=''; GREEN=''; BLUE=''; PINK=''; PURPLE=''; GRAY=''
else
  R=$'\033[0m'
  NEUTRAL=$'\033[1m'          # bold, terminal foreground: readable on light and dark
  YELLOW=$'\033[33m'
  ORANGE=$'\033[38;5;208m'
  GREEN=$'\033[32m'
  BLUE=$'\033[34m'
  PINK=$'\033[38;5;204m'
  PURPLE=$'\033[38;5;141m'
  GRAY=$'\033[38;5;245m'
fi

paint() { printf '%s%s%s' "$1" "$2" "$R"; }   # color, text -> colored text, reset

SEGS=()
add() { [ -n "$1" ] && SEGS+=("$1"); }

# ------------------------------------------------------------ segment 1 -----
# model + effort + fast
head=""
[ -n "$MODEL" ]   && head="$(paint "$NEUTRAL" "$MODEL")"
[ -n "$EFFORT" ]  && head="${head:+$head }$(paint "$YELLOW" "$EFFORT")"
[ "$FAST" = "1" ] && head="${head:+$head }$(paint "$ORANGE" "fast")"
add "$head"

# ------------------------------------------------------------ segment 2 -----
# cwd, home collapsed to ~
case "$DIR" in
  "$HOME")   pretty="~" ;;
  "$HOME"/*) pretty="~${DIR#"$HOME"}" ;;
  *)         pretty="$DIR" ;;
esac
add "$(paint "$GREEN" "$pretty")"

# ------------------------------------------------------------ segment 3 -----
# git branch: short sha when detached, nothing at all outside a repo
branch=""
if [ -d "$DIR" ]; then
  branch=$(git -C "$DIR" symbolic-ref --quiet --short HEAD 2>/dev/null) \
    || branch=$(git -C "$DIR" rev-parse --short HEAD 2>/dev/null) \
    || branch=""
fi
[ -n "$branch" ] && add "$(paint "$BLUE" "$branch")"

# ------------------------------------------------------------ segment 4 -----
win_fmt=$(compact "$WIN")
[ -n "$win_fmt" ] && add "$(paint "$ORANGE" "$win_fmt window")"

# ------------------------------------------------------------ segment 5 -----
if [ -n "$WEEKLY" ]; then
  add "$(paint "$PINK" "weekly ${WEEKLY}% left")"
else
  add "$(paint "$PINK" "weekly --")"
fi

# ------------------------------------------------------------ segment 6 -----
tok_fmt=$(compact "$TOKENS")
[ -n "$tok_fmt" ] && add "$(paint "$ORANGE" "$tok_fmt used")"

# ------------------------------------------------------------ segment 7 -----
if [ "$FAST" = "1" ]; then add "$(paint "$PURPLE" "Fast on")"
else                       add "$(paint "$PURPLE" "Fast off")"; fi

# --------------------------------------------------------------- print ------
sep="$(paint "$GRAY" " · ")"
out=""
for s in "${SEGS[@]}"; do
  out="${out:+$out$sep}$s"
done
printf '%s' "$out"
