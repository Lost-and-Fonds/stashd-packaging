#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 ]]; then
  printf 'Usage: package.sh BUILD_ROOT OUTPUT_DIRECTORY\n' >&2
  exit 2
fi

root=$(realpath -e -- "$1")
output=$(realpath -e -- "$2")
scratch=$(mktemp -d "$output/.ffmpeg-package.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
export LC_ALL=C TZ=UTC
umask 022

for arch in amd64 arm64; do
  name="ffmpeg-9.1-linux-$arch"
  stage="$scratch/$name"
  mkdir -p "$stage/bin"
  install -m 0555 "$root/build-$arch/out/"{ffmpeg,ffprobe} "$stage/bin/"
  tar -xOf "$root/inputs/ffmpeg-9.1.tar.xz" ffmpeg-9.1/COPYING.GPLv3 > "$stage/COPYING.GPLv3"
  tar -xOf "$root/inputs/lame-3.100.tar.gz" lame-3.100/COPYING > "$stage/LAME-COPYING"
  (cd "$stage"; sha256sum bin/ffmpeg bin/ffprobe > EXECUTABLE-SHA256SUMS)
  tar --format=ustar --sort=name --mtime=@1795133900 --owner=0 --group=0 \
    --numeric-owner -cJf "$scratch/$name.tar.xz" -C "$scratch" "$name"
  mv -T --no-clobber "$scratch/$name.tar.xz" "$output/$name.tar.xz"
  test ! -e "$scratch/$name.tar.xz"
done
