# The video rooms from their releases: the room service (one static executable), the room page (one tarball) and the image
# the cluster imports. Assembled, never compiled: the files are the ones the release run of each repository
# published, and the hash of each is in releases.nix.
{ pkgs }:
let
  releases = import ../releases.nix;
  fetchrelease = import ./fetchrelease.nix;
  forge = "https://forge.corbet.ch/corbet-studio";

  cstm =
    let r = releases.cstm; file = "cstm-v${r.version}-x86_64-unknown-linux-musl"; in
    pkgs.stdenvNoCC.mkDerivation {
      pname = "cstm";
      inherit (r) version;
      src = fetchrelease { name = file; url = "${forge}/cstm/releases/download/v${r.version}/${file}"; inherit (r) hash; };
      dontUnpack = true;
      dontBuild = true;
      dontFixup = true;
      installPhase = "install -Dm755 $src $out/bin/cstm";
      meta.mainProgram = "cstm";
    };

  cstw =
    let r = releases.cstw; file = "cstw-v${r.version}.tar.gz"; in
    pkgs.stdenvNoCC.mkDerivation {
      pname = "cstw";
      inherit (r) version;
      src = fetchrelease { name = file; url = "${forge}/cstw/releases/download/v${r.version}/${file}"; inherit (r) hash; };
      dontUnpack = true;
      dontBuild = true;
      dontFixup = true;
      installPhase = "mkdir -p $out/share/cstw && tar -xzf $src -C $out/share/cstw";
    };

  # corbet/cstm: the executable, the page at /share/cstw (CSTM_STATIC_DIR of the Deployment), the CA bundle and a passwd entry for
  # the user. No credential and no configuration: every value arrives as environment and mounted Secrets. No tag is given, so the
  # tag is the hash of the content and the Deployment that names it is pinned to exactly this build.
  cstmimage = pkgs.dockerTools.buildLayeredImage {
    name = "corbet/cstm";
    contents = [ cstm cstw pkgs.cacert pkgs.dockerTools.fakeNss ];
    extraCommands = "mkdir -m 1777 tmp";
    config = {
      Entrypoint = [ "${cstm}/bin/cstm" ];
      Env = [ "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt" ];
      User = "65534:65534";
    };
  };
in
{ inherit cstm cstw cstmimage; }
