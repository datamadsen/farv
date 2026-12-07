# Trigger ghostty config reload
pgrep -x ghostty &>/dev/null || exit 0

# Ghostty 1.2 and later reload their configuration on SIGUSR2. That works on
# every compositor and leaves window focus alone. (Older versions would be
# killed by the signal, hence the version check.)
version=$(ghostty --version 2>/dev/null | sed -n 's/^Ghostty \([0-9]*\)\.\([0-9]*\).*/\1 \2/p')
read -r major minor <<<"$version"
if [[ -n "$major" ]] && { ((major > 1)) || ((major == 1 && minor >= 2)); }; then
  pkill -USR2 -x ghostty
  exit 0
fi

# Older Ghostty: focus each window through Hyprland and send the reload key
# combo. (Uses the classic dispatcher syntax, which a Lua-configured Hyprland
# does not accept.)
ghostty_addresses=$(hyprctl clients -j | jq -r '.[] | select(.class == "com.mitchellh.ghostty") | .address')

if [[ -n "$ghostty_addresses" ]]; then
  # Save current active window
  current_window=$(hyprctl activewindow -j | jq -r '.address')

  # Focus each ghostty window and send reload key combo
  while IFS= read -r address; do
    hyprctl dispatch focuswindow "address:$address" >/dev/null
    sleep 0.1
    hyprctl dispatch sendshortcut "CTRL SHIFT, comma, address:$address" >/dev/null
  done <<<"$ghostty_addresses"

  # Return focus to original window
  if [[ -n "$current_window" ]]; then
    hyprctl dispatch focuswindow "address:$current_window" >/dev/null
  fi
fi
