{
  description = "The deployer of the calendar plan and the video rooms: packages the calendar tool (calp) next to the pinned stalwart-cli, and the room service with its page from their releases, for the deploying side (infra) to put into an image.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # The upstream management CLI, pinned on its own: its version has to speak the protocol of the Stalwart server it
    # talks to (stalwart-cli 1.0.14 is the one verified against server 1.2.1; the main nixpkgs of this flake carries an
    # older one, nixos-unstable already a 2.x). A bump of this input is a deliberate step, checked against the server.
    # The pin is this repository's own: nixmail pins its own revision of stalwart-cli.
    nixpkgs-stalwart-cli.url = "github:NixOS/nixpkgs/537e4f88009495271aeac2009473f51193d65808";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stalwart-cli,
    }:
    let
      lib = nixpkgs.lib;
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = lib.genAttrs supportedSystems;
    in
    {
      # `stalwart-cli snapshot ... | calp drift calendar.json -`
      #
      # `calp`, the video rooms and the sync service exist for x86_64-linux only (the releases hold one executable for it): `calp`, the image `calpimage`, `cstm`, `cstw`, the image `cstmimage`, `calg` and the image `calgimage`.
      packages = forAllSystems (
        system:
        let
          stalwart-cli = nixpkgs-stalwart-cli.legacyPackages.${system}.stalwart-cli;
        in
        {
          inherit stalwart-cli;
        }
        // lib.optionalAttrs (system == "x86_64-linux") (
          let
            pkgs = import nixpkgs { inherit system; };
          in
          import ./pkgs/calp.nix { inherit pkgs stalwart-cli; }
          // import ./pkgs/rooms.nix { inherit pkgs; }
          // import ./pkgs/calg.nix { inherit pkgs; }
        )
      );

      checks = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          # The tools evaluate (derivation paths only, string context discarded): a broken input or an
          # unevaluable package fails here without building either.
          calendar-plan-tools = pkgs.writeText "nixcal-plan-tools-drvpaths" (
            builtins.unsafeDiscardStringContext (
              "${self.packages.${system}.stalwart-cli.drvPath}\n"
              +
                lib.optionalString (system == "x86_64-linux")
                  "${self.packages.${system}.calp.drvPath}\n${self.packages.${system}.calpimage.drvPath}\n${
                    self.packages.${system}.cstm.drvPath
                  }\n${self.packages.${system}.cstw.drvPath}\n${self.packages.${system}.cstmimage.drvPath}\n${
                    self.packages.${system}.calg.drvPath
                  }\n${self.packages.${system}.calgimage.drvPath}\n"
            )
          );
        }
        // (import ./checks {
          inherit
            self
            pkgs
            lib
            system
            ;
        })
      );

      formatter = forAllSystems (system: (import nixpkgs { inherit system; }).nixfmt);
    };
}
