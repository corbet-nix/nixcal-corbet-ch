Checks are selected through `.ci/ccid.toml` and run by the pinned shared ccid runner on a trusted worker.

A push or pull request runs `native`, `eval` and `list`; the multi-system evaluation (`all-systems`) runs only by hand, through the `heavy` workflow (`workflow_dispatch`). Native Linux success does not certify a foreign architecture, a separately selected image or hardware gate, or publication. Use `list` to inspect available native Nix checks, and select existing results or affected checks before scheduling more work.
