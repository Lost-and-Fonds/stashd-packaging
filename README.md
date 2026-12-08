# stashd-packaging

`stashd-pack` turns a staged Stashd plugin directory into a local OCI image
layout. Run it as an unprivileged user on Linux with Bash, GNU coreutils,
`find`, umoci **0.6.0** and ORAS **1.3.3**. Provider workflows should install
those versions by verified checksum. The tools can be selected by
`STASHD_UMOCI_BINARY` and `STASHD_ORAS_BINARY`.

```sh
digest=$(./stashd-pack ./staged-root linux-amd64 ./plugin-layout)
oras cp --from-oci-layout "./plugin-layout@$digest" "ghcr.io/OWNER/PLUGIN:VERSION"
```

The second command belongs in a provider's authorised publishing job.
`stashd-pack` makes no registry calls. It prints the manifest digest to
stdout and never replaces an existing layout. The image is tagged `stashd`
in the layout, with one gzip layer and the platform label used by the
existing provider images. `linux-arm64` is also supported; callers stage the
artifacts for that architecture before packing.

Legacy providers can run `./stashd-stage-helpers STAGED_ROOT PLATFORM`
after staging their locked dependencies. It installs exact, checksum-
verified helper bytes from `stashd-plugin/helpers.lock.json`, using only
Python 3.11+ and curl. For an offline build, preseed a directory named by
download SHA-256 (`$STASHD_HELPER_CACHE/<sha256>`); a cached input goes
through the same verification as an HTTPS download.

Stage only the files intended for distribution. Providers prepare locked
dependencies, verify helper downloads and their provenance, and validate
the package with the applicable host or contract tools. The packer preserves
bytes, permissions and symlinks. It does not infer entrypoints, install
dependencies, validate the manifest schema, rewrite packages, or copy from a
Core or SDK checkout. Both the canonical root `stashd-plugin.json` and the
legacy `stashd-plugin/plugin.json` can be packed. Packaging one format
does not make a host for the other format accept it.

## Preserve release inputs

Keep every runtime helper's exact download at a durable, versioned location
under the provider's control before a release depends on it. Record both the
download and extracted executable hashes, platform, origin and licence.
For a rebuilt helper, retain pinned source, dependent sources, patches,
recipe, toolchain identities and any required notices or corresponding
source alongside the release. For any helper with a corresponding-source
obligation, publish the complete applicable source for the shipped
binaries, including dependencies, modifications and scripts needed to
build them. Put the exact, checksum-pinned source location and applicable
licence notices in the plugin artifact as well as the release notes. A
rolling upstream URL, cache, or short-retention CI artifact is not a
preservation copy. Exercise a fresh build from the preserved inputs
before switching release workflows.

`tests/smoke.sh` checks a native-shaped package round trip, repeatable
manifest digests, and rejection of an existing output or an unstageable tree.
For legacy compatibility, `tests/compare-layout.sh LEGACY_OCI_LAYOUT PLATFORM`
unpacks the existing builder's layout and requires the new layout to have
the exact same manifest digest. Run it on the supported provider
platforms before switching workflows. Existing published tags remain
untouched.
