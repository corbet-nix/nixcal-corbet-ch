# The calendar sync service from its release: the one executable the release run of the calg repository published (the page is embedded),
# and the image of it. The hash of the executable is in releases.nix. Assembled, never compiled.
#
# The release binary is dynamically linked: it needs the system SQLite (the engine's `sqlite` feature), the C library and libgcc_s, and it
# carries the interpreter and library paths of the runner that built it. autoPatchelfHook sets both again for the store paths of this
# flake (the old runpath is removed first, so no path of the build runner stays in the closure).
{ pkgs }:
let
  releases = import ../releases.nix;
  fetchrelease = import ./fetchrelease.nix;
  r = releases.calg;
  file = "calg-x86_64-linux-gnu";

  calg = pkgs.stdenv.mkDerivation {
    pname = "calg";
    inherit (r) version;
    src = fetchrelease { name = file; url = "https://forge.corbet.ch/corbet-cal/calg/releases/download/v${r.version}/${file}"; inherit (r) hash; };
    dontUnpack = true;
    dontBuild = true;
    nativeBuildInputs = [ pkgs.autoPatchelfHook pkgs.patchelf ];
    buildInputs = [ pkgs.sqlite pkgs.stdenv.cc.cc.lib ];
    installPhase = ''
      install -Dm755 $src $out/bin/calg
      patchelf --remove-rpath $out/bin/calg
    '';
    meta.mainProgram = "calg";
  };

  # corbet/calg:<version>: the executable, a CA bundle for the outbound TLS (Keeper, the calendars, the identity provider) and a passwd entry for the
  # user. No credential and no configuration: every value arrives as environment and mounted Secrets (declared with the Deployment). The tag is the
  # release's version, which the Deployment names.
  calgimage = pkgs.dockerTools.buildLayeredImage {
    name = "corbet/calg";
    tag = r.version;
    contents = [ calg pkgs.cacert pkgs.dockerTools.fakeNss ];
    extraCommands = "mkdir -m 1777 tmp";
    config = {
      Entrypoint = [ "${calg}/bin/calg" "serve" ];
      Env = [ "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt" ];
      ExposedPorts."8480/tcp" = { };
      User = "10001:10001";
    };
  };
in
{ inherit calg calgimage; }
