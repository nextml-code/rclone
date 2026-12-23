# nextml build: rclone v1.76.1 with golang.org/x/net v0.64.0

Branch `nextml-v1.76.1-xnet0.64` builds `rclone-bin==1.76.1+xnet0.64`, a
wheel in the layout of the PyPI rclone-bin wheels, published on nextml's
package index and shipped in the Deutsche Bahn on-prem delivery
(deepinspection-track-processing-deutsche-bahn).

Why: rclone's v1.76.1 release has golang.org/x/net v0.62.0, which DB's
dependency scan (Grype) flags High: GO-2026-7051 (CVE-2026-97044, IDNA) and
GO-2026-7052. rclone updated it to v0.64.0 on master after v1.76.1
(ef60470c51). Drop this build once an rclone release has it.

What differs from the tag `v1.76.1`:

- ef60470c51 cherry-picked: golang.org/x/net v0.64.0, with x/crypto, sync,
  sys, term and text as it pulls them in.
- `rclone version` says `v1.76.1+xnet0.64`.
- `nextml-build.sh` and this file.

Built as rclone builds its releases, with the same Go (1.27.5): the script
on the tag `v1.76.1` gives rclone's own release binary, apart from the Go
build ID. The build is reproducible.

Build: `./nextml-build.sh`, then `nextml-dist/`.
