# nixcal

The deployer flake of the calendar family (`corbet-cal`, repositories `cal*`), the sibling of nixmail for mail.
It holds no calendar logic. It pins the programs and exposes them as packages, so one pin moves them together.

## What it deploys

The calendar plan tools (`x86_64-linux`, plus `stalwart-cli` on all supported systems) are assembled from the public `corbet-cal/calp` release and the pinned upstream CLI:

| Package | What it is |
|---|---|
| `packages.x86_64-linux.calp` | the calendar plan tool (repository `calp`), shipping the static `calp` executable together with its job scripts (`bin/calp-drift`, `bin/calp-apply`) from the `v<version>` release |
| `packages.x86_64-linux.calpimage` | the layered image `corbet/cal-plan`: `calp`, `stalwart-cli`, shell and core utilities, a CA bundle, user 65534; no tag, so the tag is the hash of the content |
| `packages.<system>.stalwart-cli` | the upstream CLI, pinned to the version verified against the Stalwart server (the same pin as nixmail; a bump is a deliberate step) |

Calendar itself is Stalwart's built-in calendar; calp owns its declaration (CalendarScheduling, dav service keys, calendar role permissions).

The video meetings (`x86_64-linux`) are assembled from the releases of their code repositories; nothing here is compiled:

| Package | What it is |
|---|---|
| `packages.x86_64-linux.cstm` | the meeting service, the one static executable of the release `cstm-v<version>-x86_64-unknown-linux-musl` |
| `packages.x86_64-linux.cstw` | the meeting page, the release tarball `cstw-v<version>.tar.gz` unpacked to `share/cstw` |
| `packages.x86_64-linux.cstmimage` | the layered image `corbet/cstm`: the executable, the page at `/share/cstw`, a CA bundle, user 65534; no tag, so the tag is the hash of the content |

The calendar sync service (`x86_64-linux`) comes the same way from the release of `corbet-cal/calg` (a public repository, so no credential is needed):

| Package | What it is |
|---|---|
| `packages.x86_64-linux.calg` | the release executable `calg-x86_64-linux-gnu` (the sync page is embedded), its interpreter and library paths set again for the store (`autoPatchelfHook`: system SQLite, libgcc_s, glibc) |
| `packages.x86_64-linux.calgimage` | the layered image `corbet/calg:<version>`: the executable as `calg serve`, a CA bundle, user 10001 |

`releases.nix` holds the version and the SHA-256 (SRI) of each file as the release's `SHA256SUMS` lists it; a new release is a change of that file. The two video-meeting repositories (`cstm` and `cstw`) are
private, so release files are fetched by the Nix daemon itself (`pkgs/fetchrelease.nix`, the builtin fetcher), which reads the forge with the `netrc-file` of the
deploying host's daemon configuration (public repositories `calp` and `calg` need no credential).

## Quick start

```nix
inputs.nixcal.url = "git+https://git.corbet.ch/corbet-nix/nixcal-corbet-ch.git";
```

`nix build .#calp` and `nix build .#stalwart-cli` need no credential. `cstm`, `cstw` and `cstmimage` fetch from private repositories and build only on a host whose Nix daemon has a `netrc-file` entry for the forge.

## Path

```
family repo (calp, released) -> nixcal (this flake: packages) -> infra (flake input, image + node import) -> workloads (image tag, drift job)
```

1. A change lands in the family repository (`calp`).
2. nixcal moves the version and hash of `calp` in `releases.nix` and keeps the stalwart-cli pin.
3. infra takes nixcal as a flake input and builds an image from `calp` and `stalwart-cli` (same shape as the mail plan image).
   FUTURE: not wired yet.
4. workloads names the image by its content hash and runs the drift job with the declaration file. FUTURE: not wired yet.

Other cal* programs (a Bulwark calendar settings tool, a sync config tool) become further packages here when they exist. FUTURE.

## Checks

- `nix flake check`: runs `calendar-plan-tools` and `eval-contracts` on all supported systems, plus the public release smoke checks `calp-smoke` and `calg-smoke` on `x86_64-linux`, without ever building or fetching the private `cstm`/`cstw` packages.
- `nix fmt`: formats Nix files with `nixfmt`.
- `nix build .#calp`: builds the public `calp` package directly.

License: MIT (LICENSE).
