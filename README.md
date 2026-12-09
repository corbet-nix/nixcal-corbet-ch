# nixcal-corbet-ch

The deployer flake of the calendar family (`corbet-cal`, repositories `cal*`), the sibling of nixmail for mail.
It holds no calendar logic. It pins the programs and exposes them as packages, so one pin moves them together.

## What it deploys

`packages.<system>.calp` is the calendar plan tool (repository `calp`). `packages.<system>.stalwart-cli` is the upstream CLI,
pinned to the version verified against the Stalwart server (the same pin as nixmail; a bump is a deliberate step).
Calendar itself is Stalwart's built-in calendar; calp owns its declaration (CalendarScheduling, dav service keys, calendar role permissions).

## Path

```
family repo (calp) -> nixcal (this flake: packages) -> infra (flake input, image + node import) -> workloads (image tag, drift job)
```

1. A change lands in the family repository (`calp`).
2. nixcal moves its `calp` input (`nix flake update calp`) and keeps the stalwart-cli pin.
3. infra takes nixcal as a flake input and builds an image from `calp` and `stalwart-cli` (same shape as the mail plan image).
   FUTURE: not wired yet.
4. workloads names the image by its content hash and runs the drift job with the declaration file. FUTURE: not wired yet.

Other cal* programs (a Bulwark calendar settings tool, a sync config tool) become further packages here when they exist. FUTURE.

## Checks

`nix build .#calp`, `nix flake check` (evaluates the package derivations).

License: MIT (LICENSE).

## Design direction

Design decisions for the system this repository is part of.

- Meeting links use paths, not per-person subdomains.
