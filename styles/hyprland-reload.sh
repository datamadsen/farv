#!/bin/bash
# Hyprland reads the style's tokens when it loads its configuration.

source /usr/share/farv/lib/utils.sh

if ! has_command hyprctl; then
  exit 0
fi

hyprctl reload >/dev/null 2>&1
