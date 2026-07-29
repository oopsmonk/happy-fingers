#!/usr/bin/env bash

# List all shell functions defined in ~/.bashrc.d, with their descriptions.
bashrc-list() {
  local dir
  dir="$(dirname "${BASH_SOURCE[0]}")"

  for file in "$dir"/*.sh; do
    [[ "$(basename "$file")" == "help.sh" ]] && continue

    awk '
      /^[[:space:]]*#/ { comment = $0; next }
      # Skip functions with a leading underscore: private by convention.
      /^[a-zA-Z][a-zA-Z0-9_-]*\(\)/ {
        match($0, /^[a-zA-Z][a-zA-Z0-9_-]*/)
        fname = substr($0, RSTART, RLENGTH)
        sub(/^[[:space:]]*#[[:space:]]*/, "", comment)
        printf "  \033[1;32m%s\033[0m\n    %s\n", fname, comment
        comment = ""
        next
      }
      { comment = "" }
    ' "$file"

  done
}
