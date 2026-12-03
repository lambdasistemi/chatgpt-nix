# Regenerate source.json from upstream's own metadata: the apt index for the
# app and the public LATEST.json manifest for the Codex primary runtime.
# Upstream publishes SHA256 digests for both, so nothing is downloaded here.
# Requires `nix` on PATH for hash conversion.

BASE=https://persistent.oaistatic.com
OUT=${1:-source.json}

fetch() {
  curl --fail --location --silent --show-error --connect-timeout 15 --max-time 120 "$@"
}

sri() {
  nix --extra-experimental-features nix-command hash convert --hash-algo sha256 --to sri "$1"
}

field() {
  sed -n "s/^$1: //p" <<<"$2" | head -n 1
}

result='{}'
for entry in "x86_64-linux amd64 linux-x64" "aarch64-linux arm64 linux-arm64"; do
  read -r system arch runtime_platform <<<"$entry"

  meta=$(fetch "$BASE/codex-app-prod/linux/deb/dists/stable/main/binary-$arch/Packages.gz" | gzip -dc)
  [[ $(field Package "$meta") == chatgpt ]] || { echo "unexpected package for $arch" >&2; exit 1; }
  version=$(field Version "$meta")
  url="$BASE/codex-app-prod/linux/deb/$(field Filename "$meta")"
  hash=$(sri "$(field SHA256 "$meta")")

  runtime=null
  manifest=$(mktemp)
  status=$(curl --location --silent --show-error --connect-timeout 15 --max-time 120 \
    --output "$manifest" --write-out '%{http_code}' \
    "$BASE/codex-primary-runtime/latest/$runtime_platform/LATEST.json")
  if [[ $status == 200 ]]; then
    runtime=$(jq --arg hash "$(sri "$(jq -r .archiveSha256 "$manifest")")" \
      '{version: .bundleVersion, src: {url: .archiveUrl, hash: $hash}}' "$manifest")
  elif [[ $status != 404 ]]; then
    echo "runtime manifest for $runtime_platform returned HTTP $status" >&2
    exit 1
  fi
  rm -f "$manifest"

  result=$(jq --arg s "$system" --arg v "$version" --arg u "$url" --arg h "$hash" \
    --argjson r "$runtime" \
    '.[$s] = {version: $v, src: {url: $u, hash: $h}, primaryRuntime: $r}' <<<"$result")
done

jq . <<<"$result" >"$OUT"
echo "wrote $OUT" >&2
