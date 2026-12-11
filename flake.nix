{
  description = "The deployer of the calendar plan and the video rooms: packages the calendar tool (calp) next to the pinned stalwart-cli, and the room service with its page from their releases, for the deploying side (infra) to put into an image.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # The calendar plan tool (declaration, snapshot extract, drift). This repository is its deployer: it exposes the
    # package (`packages.<system>.calp`) that the deploying side puts into an image or onto a host.
    calp = {
      url = "git+https://forge.corbet.ch/corbet-cal/calp.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The upstream management CLI, pinned on its own: its version has to speak the protocol of the Stalwart server it
    # talks to (stalwart-cli 1.0.14 is the one verified against server 1.2.1; the main nixpkgs of this flake carries an
    # older one, nixos-unstable already a 2.x). A bump of this input is a deliberate step, checked against the server.
    # Same pin as nixmail: the two deployers move together.
    nixpkgs-stalwart-cli.url = "github:NixOS/nixpkgs/59de3888742687e1d2c2a2cbd3e07dd08ea89130";
  };

  outputs = { self, nixpkgs, calp, nixpkgs-stalwart-cli }:
    let
      lib = nixpkgs.lib;
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = lib.genAttrs supportedSystems;
    in
    {
      # `stalwart-cli snapshot ... | calp drift calendar.json -`
      #
      # The video rooms exist for x86_64-linux only (the releases hold one executable for it): `cstm`, `cstw` and the image `cstmimage`.
      packages = forAllSystems (system: {
        calp = calp.packages.${system}.calp;
        stalwart-cli = nixpkgs-stalwart-cli.legacyPackages.${system}.stalwart-cli;
      } // lib.optionalAttrs (system == "x86_64-linux") (import ./pkgs/rooms.nix { pkgs = import nixpkgs { inherit system; }; }));

      checks = forAllSystems (system:
        let pkgs = import nixpkgs { inherit system; };
        in {
          # The tools evaluate (derivation paths only, string context discarded): a broken input or an
          # unevaluable package fails here without building either.
          calendar-plan-tools = pkgs.writeText "nixcal-plan-tools-drvpaths"
            (builtins.unsafeDiscardStringContext
              ("${self.packages.${system}.calp.drvPath}\n${self.packages.${system}.stalwart-cli.drvPath}\n"
                + lib.optionalString (system == "x86_64-linux")
                  "${self.packages.${system}.cstm.drvPath}\n${self.packages.${system}.cstw.drvPath}\n${self.packages.${system}.cstmimage.drvPath}\n"));
        });
    };
}
