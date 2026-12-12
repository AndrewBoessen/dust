{
  description = "Dust — a high-availability, decentralized file storage system";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-utils.url = "github:numtide/flake-utils";

    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, flake-utils, ... }:
    let
      # Builds dust/dustctl against whatever nixpkgs it's applied to. Used
      # internally with this flake's locked nixpkgs, and exported as
      # `overlays.unpinned` for consumers who want to share their own
      # nixpkgs (and accept that toolchain bumps there may break the build).
      buildOverlay = final: prev:
        let
          # The umbrella apps require `elixir ~> 1.19`, but beam28Packages
          # defaults to 1.18.x. Newer nixpkgs `mixRelease`/`fetchMixDeps`
          # no longer accept an `elixir` arg, so scope the whole package
          # set to 1.19 instead and let mixRelease pick it up.
          #
          # The scope-override function is named differently across nixpkgs
          # vintages (`overrideScope` on older beam sets, `extend` on
          # newer ones), so pick whichever the consumer's nixpkgs exposes.
          beamPackages =
            let
              base = final.beam28Packages or final.beamPackages;
              overrideElixir = bfinal: bprev: { elixir = bprev.elixir_1_19; };
            in
            if base ? overrideScope then base.overrideScope overrideElixir
            else if base ? overrideScope' then base.overrideScope' overrideElixir
            else base.extend overrideElixir;
          tsnetSidecar = final.callPackage ./nix/tsnet-sidecar.nix { };
        in
        {
          dust = final.callPackage ./nix/daemon.nix {
            inherit beamPackages tsnetSidecar;
          };

          dustctl = final.callPackage ./nix/cli.nix {
            inherit beamPackages;
          };
        };

      # The NixOS module, defaulting `services.dust.package` to this
      # flake's locked build so no overlay is needed.
      nixosModule = { lib, pkgs, ... }: {
        imports = [ ./nix/module.nix ];
        services.dust.package =
          lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.dust;
      };
    in
    {
      nixosModules = {
        default = nixosModule;
        dust = nixosModule;
      };

      overlays = {
        # Adds `pkgs.dust` / `pkgs.dustctl`, built with this flake's locked
        # nixpkgs so consumer nixpkgs updates can't change the toolchain.
        default = final: prev:
          let system = final.stdenv.hostPlatform.system; in
          {
            dust = self.packages.${system}.dust;
            dustctl = self.packages.${system}.dustctl;
          };

        unpinned = buildOverlay;
      };
    } // flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ buildOverlay ];
        };

        beamPackages = pkgs.beam28Packages or pkgs.beamPackages;
      in
      {
        packages = {
          default = pkgs.dust;
          dust = pkgs.dust;
          dustctl = pkgs.dustctl;
          tsnet-sidecar = pkgs.callPackage ./nix/tsnet-sidecar.nix { };
        };

        apps = {
          default = {
            type = "app";
            program = "${pkgs.dust}/bin/dust";
          };
          dust = {
            type = "app";
            program = "${pkgs.dust}/bin/dust";
          };
          dustctl = {
            type = "app";
            program = "${pkgs.dustctl}/bin/dustctl";
          };
        };

        # Dev shell — mirrors the previous `shell.nix`. Kept as the source
        # of truth; `shell.nix` is now a thin flake-compat shim.
        devShells.default = pkgs.mkShell {
          name = "dust-dev";

          buildInputs = [
            beamPackages.erlang
            beamPackages.elixir_1_19

            pkgs.go
            pkgs.rustc
            pkgs.cargo
            pkgs.rustfmt
            pkgs.clippy

            pkgs.cmake
            pkgs.gcc
            pkgs.gnumake
            pkgs.pkg-config

            pkgs.git

            pkgs.snappy
            pkgs.openssl
            pkgs.zlib
            pkgs.zstd
            pkgs.lz4
            pkgs.bzip2
            pkgs.xz

            # Required by phoenix_live_reload's file_system watcher in dev.
            pkgs.inotify-tools
          ];

          shellHook = ''
            export MIX_HOME="$PWD/.mix"
            export HEX_HOME="$PWD/.hex"
            export PKG_CONFIG_PATH="${pkgs.snappy.dev}/lib/pkgconfig:${pkgs.openssl.dev}/lib/pkgconfig:$PKG_CONFIG_PATH"

            echo "Dust dev shell"
            echo "  erlang : $(erl -eval 'io:format(\"~s\", [erlang:system_info(otp_release)]), halt().' -noshell 2>/dev/null)"
            echo "  elixir : $(elixir --short-version 2>/dev/null)"
            echo "  go     : $(go version 2>/dev/null | cut -d' ' -f3)"
            echo "  rustc  : $(rustc --version 2>/dev/null | cut -d' ' -f2)"
          '';
        };

        formatter = pkgs.nixpkgs-fmt;

        checks = {
          inherit (self.packages.${system}) dust dustctl tsnet-sidecar;
        };
      });
}
