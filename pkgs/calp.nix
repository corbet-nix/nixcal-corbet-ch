# The calendar plan tool from its release: one static executable, the file the release run of the calp repository published; the hash is in releases.nix.
# Assembled, never compiled.
{ pkgs }:
let
  releases = import ../releases.nix;
  fetchrelease = import ./fetchrelease.nix;
  r = releases.calp;
  file = "calp-v${r.version}-x86_64-unknown-linux-musl";
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "calp";
  inherit (r) version;
  src = fetchrelease { name = file; url = "https://forge.corbet.ch/corbet-cal/calp/releases/download/v${r.version}/${file}"; inherit (r) hash; };
  dontUnpack = true;
  dontBuild = true;
  dontFixup = true;
  installPhase = "install -Dm755 $src $out/bin/calp";
  meta.mainProgram = "calp";
}
