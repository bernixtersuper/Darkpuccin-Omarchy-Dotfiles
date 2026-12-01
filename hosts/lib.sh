# Per-machine sync rules, sourced by sync.sh and install.sh.
#
# Each machine has a profile name and a hosts/<profile>.skip file listing the
# repo paths that machine must NEVER sync, in either direction:
#   sync.sh    (live -> repo)  won't copy this machine's version into the repo
#   install.sh (repo -> live)  won't overwrite this machine's version
#
# Profile detection (hostnames are both "berni", so go by hardware):
#   DOTFILES_HOST=<name>        explicit override
#   DMI says ThinkPad           -> thinkpad
#   anything else               -> desktop
#
# .skip format: one repo-relative path per line, # comments allowed.
#   exact path       .config/hypr/monitors.lua
#   glob             .config/cliamp/playlists/*
#   directory        etc/        (trailing slash = everything under it)

dotfiles_host() {
  if [[ -n "${DOTFILES_HOST:-}" ]]; then echo "$DOTFILES_HOST"; return; fi
  local dmi
  dmi="$(cat /sys/class/dmi/id/product_version /sys/class/dmi/id/product_family 2>/dev/null)"
  if [[ "$dmi" == *ThinkPad* ]]; then echo thinkpad; else echo desktop; fi
}

# Fills HOST_SKIPS with the patterns from hosts/<profile>.skip.
load_host_skips() {
  local repo="$1" file line
  HOST_NAME="$(dotfiles_host)"
  HOST_SKIPS=()
  file="$repo/hosts/$HOST_NAME.skip"
  [[ -f "$file" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"; line="${line%"${line##*[![:space:]]}"}"; line="${line#"${line%%[![:space:]]*}"}"
    [[ -n "$line" ]] && HOST_SKIPS+=("$line")
  done < "$file"
}

# host_skipped <repo-relative path> -> 0 if this machine must not sync it.
host_skipped() {
  local path="$1" pat
  for pat in "${HOST_SKIPS[@]}"; do
    if [[ "$pat" == */ ]]; then
      [[ "$path" == "$pat"* ]] && return 0
    else
      # shellcheck disable=SC2053  # unquoted on purpose: glob match
      [[ "$path" == $pat ]] && return 0
    fi
  done
  return 1
}
