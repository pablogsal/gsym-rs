#!/usr/bin/env bash
set -euo pipefail

version=0.5.10
case "$(uname -m)" in
  x86_64)
    target=x86_64-unknown-linux-gnu
    checksum=2e4ef64a53c0a38d4b7d805c593b5f47ecd29821e98d81e484d03abaa0edb95f
    ;;
  aarch64)
    target=aarch64-unknown-linux-gnu
    checksum=6931b234914fa9be8686f46bd1ce71358b4be6d4cd3ce6b7082bec2313e59a8e
    ;;
  *)
    echo "cargo-cyclonedx has no reviewed release binary for $(uname -m)" >&2
    exit 1
    ;;
esac

archive="cargo-cyclonedx-${target}.tar.xz"
download_root=$(mktemp -d "${RUNNER_TEMP:-/tmp}/cargo-cyclonedx.XXXXXX")
url="https://github.com/CycloneDX/cyclonedx-rust-cargo/releases/download/cargo-cyclonedx-${version}/${archive}"

curl --proto '=https' --tlsv1.2 --fail --location --retry 3 \
  --output "$download_root/$archive" "$url"
(
  cd "$download_root"
  printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check --strict
  tar -xJf "$archive"
)

cargo_root=${CARGO_HOME:-$HOME/.cargo}
install -D -m 0755 \
  "$download_root/cargo-cyclonedx-${target}/cargo-cyclonedx" \
  "$cargo_root/bin/cargo-cyclonedx"
"$cargo_root/bin/cargo-cyclonedx" cyclonedx --version
