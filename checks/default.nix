{
  self,
  pkgs,
  lib,
  system,
}:
let
  releases = import ../releases.nix;
  isNonEmptyString = s: builtins.isString s && s != "";
  isSriSha256 = h: builtins.isString h && lib.hasPrefix "sha256-" h && builtins.stringLength h > 10;
  tagOf = img: builtins.unsafeDiscardStringContext (img.imageTag or "");
  x86 = self.packages.x86_64-linux;

  assertions = [
    {
      name = "releases.calp has non-empty version";
      ok = releases ? calp && isNonEmptyString (releases.calp.version or null);
    }
    {
      name = "releases.calg has non-empty version";
      ok = releases ? calg && isNonEmptyString (releases.calg.version or null);
    }
    {
      name = "releases.cstm has non-empty version";
      ok = releases ? cstm && isNonEmptyString (releases.cstm.version or null);
    }
    {
      name = "releases.cstw has non-empty version";
      ok = releases ? cstw && isNonEmptyString (releases.cstw.version or null);
    }
    {
      name = "releases.calp.hash.bin is SRI sha256";
      ok = isSriSha256 (releases.calp.hash.bin or null);
    }
    {
      name = "releases.calp.hash.tools is SRI sha256";
      ok = isSriSha256 (releases.calp.hash.tools or null);
    }
    {
      name = "releases.calg.hash is SRI sha256";
      ok = isSriSha256 (releases.calg.hash or null);
    }
    {
      name = "releases.cstm.hash is SRI sha256";
      ok = isSriSha256 (releases.cstm.hash or null);
    }
    {
      name = "releases.cstw.hash is SRI sha256";
      ok = isSriSha256 (releases.cstw.hash or null);
    }
    {
      name = "packages.aarch64-linux exports stalwart-cli";
      ok = self.packages ? aarch64-linux && self.packages.aarch64-linux ? stalwart-cli;
    }
    {
      name = "packages.x86_64-linux exports all 8 expected packages";
      ok =
        self.packages ? x86_64-linux
        && lib.all (name: x86 ? ${name}) [
          "stalwart-cli"
          "calp"
          "calpimage"
          "calg"
          "calgimage"
          "cstm"
          "cstw"
          "cstmimage"
        ];
    }
    {
      name = "calp has dontBuild = true";
      ok = (x86.calp.dontBuild or false) == true;
    }
    {
      name = "calp.srcBin is flat fixed-output";
      ok = (x86.calp.srcBin.outputHashMode or "") == "flat";
    }
    {
      name = "calp.srcTools is flat fixed-output";
      ok = (x86.calp.srcTools.outputHashMode or "") == "flat";
    }
    {
      name = "calg has dontBuild = true";
      ok = (x86.calg.dontBuild or false) == true;
    }
    {
      name = "calg.src is flat fixed-output";
      ok = (x86.calg.src.outputHashMode or "") == "flat";
    }
    {
      name = "cstm has dontBuild = true";
      ok = (x86.cstm.dontBuild or false) == true;
    }
    {
      name = "cstm.src is flat fixed-output";
      ok = (x86.cstm.src.outputHashMode or "") == "flat";
    }
    {
      name = "cstw has dontBuild = true";
      ok = (x86.cstw.dontBuild or false) == true;
    }
    {
      name = "cstw.src is flat fixed-output";
      ok = (x86.cstw.src.outputHashMode or "") == "flat";
    }
    {
      name = "calpimage imageName is corbet/cal-plan";
      ok = (x86.calpimage.imageName or "") == "corbet/cal-plan";
    }
    {
      name = "calpimage imageTag is non-empty and not latest";
      ok =
        let
          t = tagOf x86.calpimage;
        in
        t != "" && t != "latest";
    }
    {
      name = "calgimage imageName is corbet/calg";
      ok = (x86.calgimage.imageName or "") == "corbet/calg";
    }
    {
      name = "calgimage imageTag matches releases.calg.version";
      ok = (tagOf x86.calgimage) == releases.calg.version;
    }
    {
      name = "cstmimage imageName is corbet/cstm";
      ok = (x86.cstmimage.imageName or "") == "corbet/cstm";
    }
    {
      name = "cstmimage imageTag is non-empty and not latest";
      ok =
        let
          t = tagOf x86.cstmimage;
        in
        t != "" && t != "latest";
    }
  ];

  failures = builtins.filter (c: !c.ok) assertions;
  passedLines = lib.concatMapStringsSep "\n" (c: "PASS: ${c.name}") assertions;

  eval-contracts =
    if failures != [ ] then
      throw "eval-contracts failed:\n${lib.concatMapStringsSep "\n" (c: "  - ${c.name}") failures}"
    else
      (pkgs.writeText "nixcal-eval-contracts-${system}" "${passedLines}\n").overrideAttrs (old: {
        passthru = (old.passthru or { }) // {
          passedCount = builtins.length assertions;
        };
      });

  calp = self.packages.${system}.calp;
  calp-smoke =
    pkgs.runCommand "nixcal-calp-smoke"
      {
        nativeBuildInputs = [
          pkgs.bash
          pkgs.bintools-unwrapped
          pkgs.coreutils
          pkgs.gnugrep
        ];
      }
      ''
        set -euo pipefail

        for bin in calp calp-drift calp-apply; do
          test -x "${calp}/bin/$bin"
        done

        ver="$("${calp}/bin/calp" --version)"
        expected="calp ${releases.calp.version}"
        if [ "$ver" != "$expected" ]; then
          echo "unexpected calp version: got '$ver', expected '$expected'" >&2
          exit 1
        fi

        readelf_out="$(readelf -l "${calp}/bin/calp")"
        if printf '%s\n' "$readelf_out" | grep -q 'INTERP'; then
          echo "calp binary is not static (found ELF INTERP header)" >&2
          exit 1
        fi

        for script in calp-drift calp-apply; do
          bash -n "${calp}/bin/$script"
          shebang="$(head -n 1 "${calp}/bin/$script")"
          if ! printf '%s\n' "$shebang" | grep -Eq '^#!/nix/store/.*/bin/bash$'; then
            echo "$script has unexpected shebang: $shebang" >&2
            exit 1
          fi
        done

        cat > "$out" <<EOF
        PASS: calp --version == $expected
        PASS: calp is static (no ELF INTERP)
        PASS: calp-drift and calp-apply pass bash -n and use /nix/store/.../bin/bash shebangs
        EOF
      '';

  calg = self.packages.${system}.calg;
  calg-smoke =
    pkgs.runCommand "nixcal-calg-smoke"
      {
        nativeBuildInputs = [
          pkgs.coreutils
          pkgs.glibc.bin
          pkgs.gnugrep
          pkgs.patchelf
        ];
      }
      ''
        set -euo pipefail

        test -x "${calg}/bin/calg"

        help_out="$("${calg}/bin/calg" --help)"
        for cmd in serve check apply; do
          if ! printf '%s\n' "$help_out" | grep -qw "$cmd"; then
            echo "calg --help does not list subcommand '$cmd'" >&2
            exit 1
          fi
        done

        ldd_out="$(ldd "${calg}/bin/calg")"
        if printf '%s\n' "$ldd_out" | grep -q 'not found'; then
          echo "calg has unresolved shared libraries:" >&2
          printf '%s\n' "$ldd_out" >&2
          exit 1
        fi

        while IFS= read -r line; do
          case "$line" in
            *" => /"*)
              resolved="''${line#* => }"
              resolved="''${resolved%% *}"
              case "$resolved" in
                /nix/store/*) ;;
                *)
                  echo "calg resolved library outside /nix/store/: $resolved" >&2
                  exit 1
                  ;;
              esac
              ;;
          esac
        done <<< "$ldd_out"

        rpath="$(patchelf --print-rpath "${calg}/bin/calg")"
        if [ -n "$rpath" ]; then
          IFS=':' read -r -a rpath_entries <<< "$rpath"
          for entry in "''${rpath_entries[@]}"; do
            if [ -n "$entry" ]; then
              case "$entry" in
                /nix/store/*) ;;
                *)
                  echo "calg RPATH contains non-/nix/store/ entry: $entry" >&2
                  exit 1
                  ;;
              esac
            fi
          done
        fi

        cat > "$out" <<EOF
        PASS: calg --help lists serve, check, apply
        PASS: calg ldd resolves all libraries under /nix/store/
        PASS: calg RPATH contains only /nix/store/ entries
        EOF
      '';
in
{
  inherit eval-contracts;
}
// lib.optionalAttrs (system == "x86_64-linux") {
  inherit calp-smoke calg-smoke;
}
