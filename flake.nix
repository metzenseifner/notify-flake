{
  # description : String
  # Human-readable; not used by evaluation logic.
  description = "Small flake providing a notify-cli script";

  ##############################################################################
  # INPUTS
  #
  # inputs : { name -> Flake }
  #
  # Each entry is another flake. These bindings become arguments to
  # `outputs = { self, nixpkgs, ... }: ...`.
  ##############################################################################
  inputs = {
    # nixpkgs : Flake
    # Standard package set, pinned to a specific revision/channel.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  ##############################################################################
  # OUTPUTS
  #
  # outputs : { self : Flake, nixpkgs : Flake, ... } -> FlakeOutputs
  #
  # FlakeOutputs is an attribute set with well-known keys:
  #   - perSystem : SystemContext -> SystemOutputs
  #   - (optionally) nixosConfigurations, homeConfigurations, etc.
  ##############################################################################
  outputs = { self, nixpkgs, ... }: {
    ############################################################################
    # perSystem
    #
    # perSystem : { system : String, ... } -> SystemOutputs
    #
    # Let System be the set of system identifiers, e.g.
    #   System = { "x86_64-linux", "aarch64-darwin", ... }.
    #
    # Then:
    #   perSystem ∈ (System × ...) → SystemOutputs
    #
    # Tools (nix build/run, home-manager, etc.) pick a system s ∈ System
    # and call:
    #   perSystem { system = s; ... }
    #
    # Instead of pre-building a table { system -> SystemOutputs },
    # we expose the function System -> SystemOutputs directly.
    ############################################################################
    perSystem = { system, ... }:
      let
        ########################################################################
        # pkgs
        #
        # pkgs : PackageSet system
        #
        # Import nixpkgs specialized to this system. Think:
        #
        #   pkgs = nixpkgs.eval(system)
        #
        # So for each system s, pkgs_s is the package universe for s.
        ########################################################################
        pkgs = import nixpkgs {
          inherit system;
        };

        ########################################################################
        # notifyScript
        #
        # notifyScript : Derivation
        #
        # A derivation that builds:
        #   /nix/store/...-notify-cli/bin/notify-cli
        #
        # Using:
        #   writeScriptBin : String × String -> Derivation
        #
        # Semantics:
        #   writeScriptBin name script
        #   ≈ mkDerivation { outPath = ...; bin/name = script; }
        ########################################################################
        notifyScript = pkgs.writeScriptBin "notify-cli" ''
          #!${pkgs.python3}/bin/python3
          import runpy
          runpy.run_path("${./scripts/notify.py}", run_name="__main__")
        '';
      in
      {
        ######################################################################
        # packages
        #
        # For a fixed system s, we have:
        #
        #   packages_s : { name -> Derivation }
        #
        # i.e. a finite map from package names to derivations.
        #
        # In terms of types:
        #   packages : { name : String } -> Derivation
        #
        # When users run:
        #   nix build .#notify-cli
        #
        # Nix does roughly:
        #   let s = currentSystem in
        #   (perSystem { system = s; }).packages."notify-cli"
        ######################################################################
        packages = {
          # default : Derivation
          #
          # Conventional default package for this system:
          #   nix build .     ≡ build packages.default
          #
          default = notifyScript;

          # notify-cli : Derivation
          #
          # Named entry; enables:
          #   nix build .#notify-cli
          #
          notify-cli = notifyScript;
        };

        ######################################################################
        # apps
        #
        # apps_s : { name -> App }
        #
        # where App is a record:
        #   App = { type : "app"; program : String; }
        #
        # `nix run` looks under apps:
        #   nix run .       ≡ run apps.default.program
        #   nix run .#foo   ≡ run apps.foo.program
        #
        # So apps is a map:
        #   apps : { name : String } -> App
        ######################################################################
        apps = {
          # default : App
          default = {
            # type : "app"
            #
            # Required tag telling `nix run` this is an app.
            type = "app";

            # program : String
            #
            # Absolute path to an executable in the store:
            #
            #   notifyScript : Derivation
            #   "${notifyScript}" : "/nix/store/...-notify-cli-..."
            #
            # So:
            #   program = "/nix/store/...-notify-cli-.../bin/notify-cli"
            #
            program = "${notifyScript}/bin/notify-cli";
          };
        };
      };
  };
}
