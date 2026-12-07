#!/usr/bin/env bash
# Give Claude Code the colours of the active theme.
#
# Claude Code reads custom themes from ~/.claude/themes/<slug>.json and reloads
# them when they change, so one theme, "farv", is rewritten on every switch and
# running sessions follow along. It is built from the theme's alacritty.toml
# (terminal colours) on top of Claude Code's built-in light or dark preset.
#   args: <script dir> <theme name> <category> <current link>
source /usr/share/farv/lib/utils.sh

has_command "claude" || exit 0

theme_name="$2"
category="$3"
current="${4:-$HOME/.config/farv/current}"
colors="$current/alacritty.toml"
[ -f "$colors" ] || exit 0

# color <section> <key>: a "#rrggbb" value from the alacritty colour file
color() {
  awk -v section="[colors.$1]" -v key="$2" '
    /^\[/ { inside = ($0 == section) }
    inside && $1 == key { if (match($0, /#[0-9a-fA-F]{6}/)) { print substr($0, RSTART, RLENGTH); exit } }
  ' "$colors"
}

# mix <from> <to> <percent>: move <from> that many percent of the way to <to>
mix() {
  local a="${1#\#}" b="${2#\#}" p="$3" out="#" i x y
  for i in 0 2 4; do
    x=$((16#${a:i:2})) y=$((16#${b:i:2}))
    out+=$(printf '%02x' $(((x * (100 - p) + y * p) / 100)))
  done
  echo "$out"
}

bg=$(color primary background)
fg=$(color primary foreground)
red=$(color normal red)
green=$(color normal green)
yellow=$(color normal yellow)
blue=$(color normal blue)
magenta=$(color normal magenta)
cyan=$(color normal cyan)
for value in "$bg" "$fg" "$red" "$green" "$yellow" "$blue" "$magenta" "$cyan"; do
  [ -n "$value" ] || exit 0 # incomplete colour file: leave Claude Code alone
done

[ "$category" = "light" ] && base="light" || base="dark"

mkdir -p ~/.claude/themes
tmp=$(mktemp)
cat >"$tmp" <<JSON
{
  "name": "farv ($theme_name)",
  "base": "$base",
  "overrides": {
    "claude": "$magenta",
    "claudeShimmer": "$(mix "$magenta" "$fg" 40)",
    "text": "$fg",
    "inverseText": "$bg",
    "inactive": "$(mix "$fg" "$bg" 40)",
    "inactiveShimmer": "$(mix "$fg" "$bg" 20)",
    "subtle": "$(mix "$fg" "$bg" 65)",
    "suggestion": "$blue",
    "permission": "$blue",
    "permissionShimmer": "$(mix "$blue" "$fg" 40)",
    "remember": "$cyan",
    "success": "$green",
    "error": "$red",
    "warning": "$yellow",
    "warningShimmer": "$(mix "$yellow" "$fg" 40)",
    "merged": "$magenta",
    "promptBorder": "$(mix "$fg" "$bg" 55)",
    "promptBorderShimmer": "$(mix "$fg" "$bg" 30)",
    "planMode": "$cyan",
    "autoAccept": "$magenta",
    "bashBorder": "$red",
    "ide": "$blue",
    "diffAdded": "$(mix "$bg" "$green" 25)",
    "diffRemoved": "$(mix "$bg" "$red" 25)",
    "diffAddedDimmed": "$(mix "$bg" "$green" 12)",
    "diffRemovedDimmed": "$(mix "$bg" "$red" 12)",
    "diffAddedWord": "$(mix "$bg" "$green" 45)",
    "diffRemovedWord": "$(mix "$bg" "$red" 45)",
    "userMessageBackground": "$(mix "$bg" "$fg" 10)",
    "userMessageBackgroundHover": "$(mix "$bg" "$fg" 16)",
    "bashMessageBackgroundColor": "$(mix "$bg" "$red" 12)",
    "memoryBackgroundColor": "$(mix "$bg" "$cyan" 12)",
    "selectionBg": "$(mix "$bg" "$blue" 35)",
    "composerSidebarBackground": "$(mix "$bg" "$fg" 4)",
    "rate_limit_fill": "$blue",
    "rate_limit_empty": "$(mix "$bg" "$fg" 20)",
    "briefLabelYou": "$blue",
    "briefLabelClaude": "$magenta",
    "red_FOR_SUBAGENTS_ONLY": "$red",
    "green_FOR_SUBAGENTS_ONLY": "$green",
    "yellow_FOR_SUBAGENTS_ONLY": "$yellow",
    "blue_FOR_SUBAGENTS_ONLY": "$blue",
    "purple_FOR_SUBAGENTS_ONLY": "$magenta",
    "cyan_FOR_SUBAGENTS_ONLY": "$cyan"
  }
}
JSON
# written in place, so Claude Code never sees a half-written or stray theme file
cat "$tmp" >~/.claude/themes/farv.json
rm -f "$tmp"

# Select the theme once. Claude Code prefers the settings file over the older
# "theme" key in ~/.claude.json.
settings=~/.claude/settings.json
if [ ! -f "$settings" ]; then
  echo '{"theme": "custom:farv"}' >"$settings"
elif has_command jq && [ "$(jq -r '.theme // ""' "$settings" 2>/dev/null)" != "custom:farv" ]; then
  tmp=$(mktemp)
  jq '. + {"theme": "custom:farv"}' "$settings" >"$tmp" && cat "$tmp" >"$settings"
  rm -f "$tmp"
fi
