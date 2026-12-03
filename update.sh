#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

url=https://pkgs.superlogical.com/rex/nix/stable.tar.gz
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$work/stable.tar.gz"
# Extract only the data files. Do not execute or import the upstream packaging code.
tar -xOzf "$work/stable.tar.gz" rex/sources.json | jq -e '
  def valid_source($file; $commit):
    (.sha256 | test("^[0-9a-f]{64}$")) and
    (.url == "https://blob.superlogical.com/download/rex/stable/\($commit)/\($file)");
  .commit as $commit
  | if .channel == "stable"
      and (.version | test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))
      and ($commit | test("^[0-9a-f]{40}$"))
      and (.systems | keys == ["aarch64-darwin", "aarch64-linux", "x86_64-linux"])
      and (.systems["aarch64-darwin"] | valid_source("rex-darwin-arm64.zip"; $commit))
      and (.systems["aarch64-linux"] | valid_source("rex-linux-arm64.tar.gz"; $commit))
      and (.systems["x86_64-linux"] | valid_source("rex-linux-amd64.tar.gz"; $commit))
    then . else error("unexpected Rex stable release manifest") end
' > "$work/sources.json"

for asset in 50-rex.conf xterm-rex.bin; do
  tar -xOzf "$work/stable.tar.gz" "rex/$asset" > "$work/$asset"
  if [[ ! -s "$work/$asset" ]]; then
    echo "Missing Rex asset: $asset" >&2
    exit 1
  fi
done

mkdir -p assets
mv -- "$work/50-rex.conf" "$work/xterm-rex.bin" assets/
mv -- "$work/sources.json" sources.json
jq -r '"Rex \(.version) (\(.commit))"' sources.json
