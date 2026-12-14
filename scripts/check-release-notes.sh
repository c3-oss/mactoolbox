#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -eq 0 ]]; then
    files=(docs/releases/v*.md)
else
    [[ "$1" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 1
    files=("docs/releases/$1.md")
fi

for file in "${files[@]}"; do
    if [[ ! -f "$file" ]] || ! grep -q '[[:alnum:]]' "$file"; then
        echo "Add user-facing release notes in $file." >&2
        exit 1
    fi
done

if grep -Ein 'Developer ID|notari[sz](ation|ed)|ad hoc sign|signing (mode|identity)|GITHUB_(REF|TOKEN)|MACOS_SIGNING_MODE|^\*\*Full Changelog\*\*' "${files[@]}" README.md; then
    echo "Keep distribution details in docs/distribution.md and describe the user impact here." >&2
    exit 1
fi
