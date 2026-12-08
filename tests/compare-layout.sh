#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 ]]; then
  printf 'Usage: compare-layout.sh BASELINE_OCI_LAYOUT PLATFORM\n' >&2
  exit 2
fi

baseline=$(realpath -e -- "$1")
platform=$2
tool=$(dirname -- "$(realpath -e -- "$0")")/../stashd-pack
umoci=${STASHD_UMOCI_BINARY:-umoci}
oras=${STASHD_ORAS_BINARY:-oras}
scratch=$(mktemp -d)
trap 'chmod -R u+rwX -- "$scratch"; rm -rf -- "$scratch"' EXIT

"$umoci" unpack --rootless --image "$baseline:stashd" "$scratch/baseline"
expected=$("$oras" resolve --oci-layout "$baseline:stashd")
actual=$("$tool" "$scratch/baseline/rootfs" "$platform" "$scratch/candidate")
if [[ "$actual" != "$expected" ]]; then
  printf 'Expected %s, got %s\n' "$expected" "$actual" >&2
  exit 1
fi
printf 'Manifest reproduced: %s\n' "$actual"
