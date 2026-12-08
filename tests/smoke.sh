#!/usr/bin/env bash
set -euo pipefail

tool=$(dirname -- "$(realpath -e -- "$0")")/../stashd-pack
umoci=${STASHD_UMOCI_BINARY:-umoci}
oras=${STASHD_ORAS_BINARY:-oras}
scratch=$(mktemp -d)
trap 'chmod -R u+rwX -- "$scratch"; rm -rf -- "$scratch"' EXIT
cd -- "$scratch"

mkdir root
cat > root/stashd-plugin.json <<'EOF'
{"id":"example","version":"0.1.0","contract":"stashd:plugin@0.20.0","components":{"input":{"world":"input-world","artifact":"bin"}}}
EOF
printf '#!/bin/sh\nexit 0\n' > root/bin
chmod 0755 root/bin
ln -s bin root/alias
mkdir root/read-only
printf 'data\n' > root/read-only/file
chmod 0555 root/read-only

digest=$("$tool" root linux-amd64 one)
[[ "$digest" == "$("$tool" root linux-amd64 two)" ]]
"$oras" cp --from-oci-layout --to-oci-layout "one@$digest" copy:stashd
[[ "$digest" == "$("$oras" resolve --oci-layout copy:stashd)" ]]
"$umoci" unpack --rootless --image copy:stashd unpacked
diff -qr root unpacked/rootfs
[[ -x unpacked/rootfs/bin && $(readlink unpacked/rootfs/alias) == bin ]]
[[ $(stat -c %a unpacked/rootfs/read-only) == 555 ]]
[[ -z $(find . -maxdepth 1 -name '.stashd-pack.*' -print -quit) ]]

if "$tool" root linux-amd64 one; then
  printf 'existing layout was not rejected\n' >&2
  exit 1
fi
[[ "$digest" == "$("$oras" resolve --oci-layout one:stashd)" ]]
if "$tool" root linux-amd64 root/nested; then
  printf 'output inside the input tree was not rejected\n' >&2
  exit 1
fi
touch root/.env
if "$tool" root linux-amd64 unsafe; then
  printf 'unintended configuration was not rejected\n' >&2
  exit 1
fi
[[ ! -e unsafe ]]
