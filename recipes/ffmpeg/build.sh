#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  linux-amd64)
    triplet=x86_64-linux-gnu
    target_flags=()
    ;;
  linux-arm64)
    triplet=aarch64-linux-gnu
    target_flags=(--enable-cross-compile --cross-prefix=aarch64-linux-gnu- --arch=aarch64 --target-os=linux)
    ;;
  *)
    printf 'Usage: build.sh {linux-amd64|linux-arm64}\n' >&2
    exit 2
    ;;
esac

export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1795133900
cd /inputs
sha256sum -c <<'EOF'
1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433  ffmpeg-9.1.tar.xz
ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e  lame-3.100.tar.gz
EOF

mkdir /work/source /work/out
cd /work/source
tar -xf /inputs/lame-3.100.tar.gz
tar -xf /inputs/ffmpeg-9.1.tar.xz

cd lame-3.100
./configure --build=x86_64-linux-gnu --host="$triplet" \
  --prefix=/work/lame --enable-static --disable-shared --disable-frontend --disable-decoder
make -j"${BUILD_JOBS:-6}"
make install

cd ../ffmpeg-9.1
./configure "${target_flags[@]}" --cc="$triplet-gcc" \
  --extra-cflags=-I/work/lame/include --extra-ldflags=-L/work/lame/lib \
  --disable-autodetect --disable-shared --enable-static \
  --enable-gpl --enable-version3 --enable-libmp3lame \
  --disable-debug --disable-doc --disable-ffplay
make -j"${BUILD_JOBS:-6}" ffmpeg ffprobe
install -m 0555 ffmpeg ffprobe /work/out/
cp ffbuild/config.log /work/out/
cd /work/out
sha256sum ffmpeg ffprobe > SHA256SUMS
