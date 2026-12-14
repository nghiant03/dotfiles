#!/usr/bin/env bash
set -euo pipefail
shopt -s globstar nullglob

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RULES="$ROOT/scripts/config-rules"

case "${1:-}" in
  init|export|apply) action=$1 ;;
  *) echo "Usage: $0 init|export|apply" >&2; exit 1 ;;
esac

for rules in "$RULES"/**/*.{allow,deny}; do
  path=${rules#"$RULES"/}
  path=${path%.*}
  if [[ -e $RULES/$path.allow && -e $RULES/$path.deny ]]; then
    echo "Choose one rule file (.allow or .deny) for $path" >&2
    exit 1
  fi
  live="$HOME/.config/$path"
  template="$ROOT/$path.template"
  base=/dev/null

  if [[ $action == export ]]; then
    if [[ ! -e $live ]]; then
      echo "Skipping missing $live"
      continue
    fi
    source=$live
    target=$template
  else
    if [[ $action == init && ( -e $live || -L $live ) ]]; then
      continue
    fi
    source=$template
    target=$live
    if [[ -e $live ]]; then
      base=$live
    fi
  fi

  if [[ -L $target ]]; then
    echo "Refusing to replace symlink: $target" >&2
    exit 1
  fi
  mkdir -p "${target%/*}"
  temp=$(mktemp "${target%/*}/.${target##*/}.XXXXXXXX.tmp")
  trap 'rm -f -- "$temp"' EXIT
  gawk -f "$ROOT/scripts/config-templates.awk" "$rules" "$source" "$base" > "$temp"

  if [[ -e $target ]] && cmp -s "$temp" "$target"; then
    rm -f -- "$temp"
  else
    if [[ -e $target ]]; then
      chmod --reference="$target" "$temp"
    fi
    mv -fT -- "$temp" "$target"
    echo "Updated $target"
  fi
  trap - EXIT
done
