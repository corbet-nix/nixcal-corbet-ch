# The calendar plan tool from its release: the static executable and its job scripts (calp-drift, calp-apply)
# from the calp release, plus the layered image of it with stalwart-cli. The hashes are in releases.nix.
# Assembled, never compiled.
{ pkgs, stalwart-cli }:
let
  releases = import ../releases.nix;
  fetchrelease = import ./fetchrelease.nix;
  r = releases.calp;
  baseUrl = "https://forge.corbet.ch/corbet-cal/calp/releases/download/v${r.version}";
  binFile = "calp-v${r.version}-x86_64-unknown-linux-musl";
  toolsFile = "calp-tools-v${r.version}.tar.gz";

  calp = pkgs.stdenvNoCC.mkDerivation {
    pname = "calp";
    inherit (r) version;
    srcBin = fetchrelease {
      name = binFile;
      url = "${baseUrl}/${binFile}";
      hash = r.hash.bin;
    };
    srcTools = fetchrelease {
      name = toolsFile;
      url = "${baseUrl}/${toolsFile}";
      hash = r.hash.tools;
    };
    dontUnpack = true;
    dontBuild = true;
    dontFixup = true;
    buildInputs = [ pkgs.bash ];
    installPhase = ''
      install -Dm755 $srcBin $out/bin/calp
      tar -xzf $srcTools -C $out --no-same-owner
      patchShebangs $out/bin
    '';
    meta = {
      description = "Calendar plan tool: drift and apply of the calendar permissions and services of a Stalwart server";
      mainProgram = "calp";
    };
  };

  # corbet/cal-plan: calp, its job scripts, the pinned stalwart-cli, shell and core utilities, a CA bundle,
  # and a passwd entry for the unprivileged user. No credential and no configuration: every value arrives
  # as environment and mounted Secrets. No tag is given, so the tag is the hash of the content.
  calpimage = pkgs.dockerTools.buildLayeredImage {
    name = "corbet/cal-plan";
    contents = [
      calp
      stalwart-cli
      pkgs.bashInteractive
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.cacert
      pkgs.dockerTools.fakeNss
    ];
    extraCommands = "mkdir -m 1777 tmp";
    config = {
      Env = [
        "PATH=/bin"
        "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
      ];
      User = "65534:65534";
    };
  };
in
{ inherit calp calpimage; }
