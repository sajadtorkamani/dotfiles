#!/usr/bin/env bash
# Run claude-switch-tab.swift, compiling it first if the binary is missing or out of date.
# Karabiner runs this on ctrl+h / ctrl+l in Claude. Arguments (next|previous, --dry-run) are passed through.
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source_file="$script_directory/claude-switch-tab.swift"
binary_file="$script_directory/bin/claude-switch-tab"

if [[ ! -x "$binary_file" || "$source_file" -nt "$binary_file" ]]; then
  mkdir -p "$script_directory/bin"
  swiftc -O "$source_file" -o "$binary_file"
fi

exec "$binary_file" "$@"
