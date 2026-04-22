#!/usr/bin/env bash

# Delete local branches whose upstream has been removed, with confirmation.
git-clean-gone-force() {
  git fetch --prune

  local branches
  branches="$(git branch -vv | awk '/: gone]/{print $1}')"

  if [ -z "$branches" ]; then
    echo "No local branches with gone upstream."
    return 0
  fi

  echo "These local branches have gone upstream:"
  echo "$branches"
  echo

  read -r -p "Force delete these branches? [y/N] " confirm
  case "$confirm" in
    y|Y|yes|YES)
      echo "$branches" | xargs -r git branch -D
      ;;
    *)
      echo "Cancelled."
      ;;
  esac
}

