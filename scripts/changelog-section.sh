#!/usr/bin/env bash
#
# Print the body of the CHANGELOG.md section for a version, without its
# heading, for the notes of that version's GitHub Release.
#
#   scripts/changelog-section.sh 0.1.0
#
# Fails if CHANGELOG.md has no "## <version>" heading, or if the section under
# it is empty.

set -euo pipefail

[[ $# -eq 1 ]] || {
  echo "usage: $0 VERSION" >&2
  exit 2
}
version=$1
changelog="$(cd "$(dirname "$0")/.." && pwd)/CHANGELOG.md"

section=$(awk -v heading="## $version" '
  $0 == heading { found = 1; next }
  found && /^## / { exit }
  found { print }
' "$changelog")

# Drop the blank lines around the section.
section=$(printf '%s\n' "$section" | sed -e '/./,$!d')
section=${section%"${section##*[![:space:]]}"}

if [[ -z $section ]]; then
  echo "changelog-section: CHANGELOG.md has no section for $version" >&2
  exit 1
fi
printf '%s\n' "$section"
