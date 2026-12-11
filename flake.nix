{
  description = "The deployer of the calendar plan and the video rooms: packages the calendar tool (calp) next to the pinned stalwart-cli, and the room service (cstm) with its page (cstw), for the deploying side (infra) to put into images.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # The calendar plan tool (declaration, snapshot extract, drift). This repository is its deployer: it exposes the
    # package (`packages.<system>.calp`) that the deploying side puts into an image or onto a host.
    calp = {
      url = "git+https://forge.corbet.ch/corbet-cal/calp.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The room service of the video rooms (the booking's meeting link, the join tokens, the host actions) and its page. This repository is their deployer
    # too: `packages.<system>.cstm` (the binary) and `packages.<system>.cstw` (the static page, `share/cstw`), which the deploying side puts into ONE image.
    # The repositories are private until they are published; a build needs a builder that can read them.
    cstm = {
      url = "git+https://forge.corbet.ch/corbet-studio/cstm.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cstw = {
      url = "git+https://forge.corbet.ch/corbet-studio/cstw.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The upstream management CLI, pinned on its own: its version has to speak the protocol of the Stalwart server it
    # talks to (stalwart-cli 1.0.14 is the one verified against server 1.2.1; the main nixpkgs of this flake carries an
    # older one, nixos-unstable already a 2.x). A bump of this input is a deliberate step, checked against the server.
    # Same pin as nixmail: the two deployers move together.
    nixpkgs-stalwart-cli.url = "github:NixOS/nixpkgs/59de3888742687e1d2c2a2cbd3e07dd08ea89130";
  };

  outputs = { self, nixpkgs, calp, cstm, cstw, nixpkgs-stalwart-cli }:
    let
      lib = nixpkgs.lib;
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = lib.genAttrs supportedSystems;
    in
    {
      # `stalwart-cli snapshot ... | calp drift calendar.json -`; `cstm` serves the files of `cstw` (CSTM_STATIC_DIR=<cstw>/share/cstw)
      packages = forAllSystems (system: {
        calp = calp.packages.${system}.calp;
        cstm = cstm.packages.${system}.cstm;
        cstw = cstw.packages.${system}.cstw;
        stalwart-cli = nixpkgs-stalwart-cli.legacyPackages.${system}.stalwart-cli;
      });

      checks = forAllSystems (system:
        let pkgs = import nixpkgs { inherit system; };
        in {
          # The tools and the room service evaluate (derivation paths only, string context discarded): a broken input or an
          # unevaluable package fails here without building either.
          calendar-plan-tools = pkgs.writeText "nixcal-plan-tools-drvpaths"
            (builtins.unsafeDiscardStringContext
              "${self.packages.${system}.calp.drvPath}\n${self.packages.${system}.stalwart-cli.drvPath}\n${self.packages.${system}.cstm.drvPath}\n${self.packages.${system}.cstw.drvPath}\n");
        });
    };
}
