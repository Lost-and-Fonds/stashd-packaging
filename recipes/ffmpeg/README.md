# FFmpeg helper build

The provider helpers are built from the signed [FFmpeg 9.1 release](https://ffmpeg.org/download.html#release_9.1)
and the [LAME 3.100 release](https://lame.sourceforge.io/download.php).
Both source archives, the FFmpeg release signature, build files and
checksums are preserved in the [helper release](https://github.com/Lost-and-Fonds/stashd-packaging/releases/tag/ffmpeg-9.1-build.1).
Neither source is patched.

The build disables external library autodetection and explicitly enables
static LAME for MP3 encoding. FFmpeg's native codecs and container formats
remain available. The build does not bundle the previous third-party
hardware, codec and presentation libraries. FFmpeg binaries are
GPL-3.0-or-later (`--enable-gpl --enable-version3`). They include
[LAME](https://lame.sourceforge.io/) under its upstream LGPL terms. The
only dynamic runtime dependencies are the system libc and libm; the
executables require glibc 2.35 or later. Preserve the notices and both
source archives with the recipe when redistributing the helpers.

The build uses an amd64 Debian image pinned by digest, with native and
cross tools from the same dated, Debian-signature-verified package
snapshot. `toolchain.tsv` records the installed toolchain packages.
The media sources are verified by SHA-256 before compiling with no
network. To reproduce the binaries, place the two source archives and
the matching `build.sh` in `inputs/`, then run from the directory
containing `Containerfile`:

```sh
podman build --platform linux/amd64 -f Containerfile -t stashd-ffmpeg-toolchain .
for arch in amd64 arm64; do
  mkdir "build-$arch"
  podman run --rm --network=none --userns=keep-id \
    -v "$PWD/inputs:/inputs:ro" -v "$PWD/build-$arch:/work" \
    stashd-ffmpeg-toolchain bash /inputs/build.sh "linux-$arch"
done
```

`package.sh` takes the directory containing the completed `build-amd64`
and `build-arm64` trees and an existing empty output directory. It
creates both archives with deterministic tar metadata. Each archive's
`EXECUTABLE-SHA256SUMS` identifies its executables; the release's
`SHA256SUMS` identifies the downloaded archive and source bytes. In a
provider lock, pin the archive's SHA-256 before extracting `bin/ffmpeg`.
