#!/usr/bin/env bash
#
# Fetch the data files and the conformance file of the pinyinjs version pinned
# in pinyinjs.json.
#
#   scripts/fetch-data.sh [--release | --ref REF | --checkout DIR] [--bundle-full]
#
# Sources, in the order the script picks them when none is given:
#
#   --ref REF       Clone KensioSoftware/pinyinjs at REF, install it and write
#                   the conformance file there. The default while pinyinjs.json
#                   has a "ref".
#   --release       Download the assets of the GitHub Release v<version>. The
#                   default once pinyinjs.json has no "ref".
#   --checkout DIR  Use a pinyinjs checkout as it stands (its data/ directory,
#                   and `pnpm conformance` run there). Needs `pnpm install` to
#                   have been run in it.
#
# The core and standard tiers, script.map and manifest.json go to
# Sources/PinyinSwift/Resources/data, which the package bundles. Every file,
# the full tier included, also goes to .pinyinjs/data for the tests, and the
# conformance file to .pinyinjs/conformance.json. --bundle-full also copies the
# full tier into the bundled directory. That copy is ignored by git.
#
# The script refuses data whose manifest.json states a format other than the
# one the package reads (supportedDataFormat in
# Sources/PinyinSwift/dictionary/Source.swift).

set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
pin="$root/pinyinjs.json"
bundled="$root/Sources/PinyinSwift/Resources/data"
extra="$root/.pinyinjs"
repository="https://github.com/KensioSoftware/pinyinjs"

bundled_files=(
  core.keys core.entries core.freq
  standard.keys standard.entries standard.freq
  script.map manifest.json
)
full_files=(full.keys full.entries full.freq full.counts)

fail() {
  echo "fetch-data: $*" >&2
  exit 1
}

# Read a top-level field of a JSON file, or print nothing if it is absent.
field() {
  plutil -extract "$2" raw -o - "$1" 2>/dev/null || true
}

version=$(field "$pin" version)
[[ -n $version ]] || fail "pinyinjs.json has no version"
pinned_ref=$(field "$pin" ref)
supported_format=$(sed -n 's/^public let supportedDataFormat = \([0-9][0-9]*\)$/\1/p' \
  "$root/Sources/PinyinSwift/dictionary/Source.swift")
[[ -n $supported_format ]] || fail "cannot read supportedDataFormat from Source.swift"

mode=""
ref=""
checkout=""
bundle_full=false
while [[ $# -gt 0 ]]; do
  case $1 in
    --release) mode=release ;;
    --ref)
      mode=ref
      ref=${2:?--ref needs a git ref}
      shift
      ;;
    --checkout)
      mode=checkout
      checkout=$(cd "${2:?--checkout needs a directory}" && pwd)
      shift
      ;;
    --bundle-full) bundle_full=true ;;
    -h | --help)
      sed -n '3,28p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) fail "unknown argument $1" ;;
  esac
  shift
done
if [[ -z $mode ]]; then
  if [[ -n $pinned_ref ]]; then
    mode=ref
    ref=$pinned_ref
  else
    mode=release
  fi
fi

staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
mkdir -p "$staging/data"

# Refuse staged data in a format the package does not read.
check_format() {
  local format
  format=$(field "$staging/data/manifest.json" format)
  if [[ $format != "$supported_format" ]]; then
    fail "manifest.json states data format '${format:-none}', and this package reads $supported_format"
  fi
}

# Copy a checkout's data and write its conformance file into the staging
# directory.
from_checkout() {
  local directory=$1
  local checkout_version
  checkout_version=$(field "$directory/package.json" version)
  if [[ $checkout_version != "$version" ]]; then
    echo "fetch-data: warning: $directory is pinyinjs $checkout_version, pinned is $version" >&2
  fi
  cp "$directory/data/"* "$staging/data/"
  check_format
  (cd "$directory" && pnpm --silent conformance "$staging/conformance.json" "$checkout_version")
}

case $mode in
  release)
    echo "Downloading pinyinjs v$version release assets"
    for file in "${bundled_files[@]}" "${full_files[@]}"; do
      curl --fail --silent --show-error --location \
        --output "$staging/data/$file" \
        "$repository/releases/download/v$version/$file"
    done
    check_format
    curl --fail --silent --show-error --location \
      --output "$staging/conformance.json" \
      "$repository/releases/download/v$version/conformance.json"
    ;;
  ref)
    echo "Building pinyinjs at $ref"
    clone="$staging/pinyinjs"
    git init --quiet "$clone"
    git -C "$clone" fetch --quiet --depth 1 "$repository.git" "$ref"
    git -C "$clone" checkout --quiet FETCH_HEAD
    (cd "$clone" && pnpm install --frozen-lockfile --silent)
    from_checkout "$clone"
    ;;
  checkout)
    echo "Using the pinyinjs checkout at $checkout"
    from_checkout "$checkout"
    ;;
esac

conformance_format=$(field "$staging/conformance.json" dataFormat)
if [[ $conformance_format != "$supported_format" ]]; then
  fail "conformance.json was written against data format '${conformance_format:-none}'"
fi

mkdir -p "$bundled" "$extra/data"
for file in "${bundled_files[@]}"; do
  cp "$staging/data/$file" "$bundled/$file"
done
for file in "${full_files[@]}"; do
  if [[ $bundle_full == true ]]; then
    cp "$staging/data/$file" "$bundled/$file"
  else
    rm -f "$bundled/$file"
  fi
done
cp "$staging/data/"* "$extra/data/"
cp "$staging/conformance.json" "$extra/conformance.json"

echo "Bundled data in ${bundled#"$root/"}, test data and conformance.json in ${extra#"$root/"}"
