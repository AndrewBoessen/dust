# NixOS Install

Dust ships a Nix flake. The release tarballs **do not work** on NixOS
(dynamic linker paths and system libraries are managed by Nix), so use
the flake's NixOS module instead.

## Daemon

Add to your system flake:

```nix
{
  inputs.dust.url = "github:AndrewBoessen/dust";

  outputs = { self, nixpkgs, dust, ... }: {
    nixosConfigurations.example = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        dust.nixosModules.default
        { services.dust.enable = true; }
      ];
    };
  };
}
```

Then `sudo nixos-rebuild switch`, and log out and back in so your shell
picks up the new group membership. The module creates a `dust` user,
provisions `/var/lib/dust` and `/var/log/dust`, and registers a systemd
unit that starts on boot. See
[Configuration → NixOS](../configuration.md#nixos) for the full list of
`services.dust.*` options.

The module runs the flake's own package, built with the nixpkgs pinned in
Dust's `flake.lock` — updating your system's nixpkgs never changes the
toolchain Dust is built with. Don't set
`inputs.dust.inputs.nixpkgs.follows = "nixpkgs"`; that swaps in your
nixpkgs and gives up the pin.

`dustctl daemon install` / `uninstall` are inert on NixOS — they exit
non-zero with a pointer back to this section, because service config is
managed declaratively here, not by writing to `/etc/systemd/system/`.

## CLI (`dustctl`)

The CLI is also exposed by the flake:

```bash
# Run without installing
nix run github:AndrewBoessen/dust#dustctl -- status

# Or install system-wide
environment.systemPackages = [
  inputs.dust.packages.${pkgs.stdenv.hostPlatform.system}.dustctl
];
```

`dust.overlays.default` is also available if you'd rather refer to
`pkgs.dust` / `pkgs.dustctl`; it provides the same pinned builds.
`dust.overlays.unpinned` instead builds Dust against *your* nixpkgs —
smaller closure, but toolchain updates there can break the build.

The Nix package builds a plain mix release (no burrito), so the
executable lives at `${pkgs.dustctl}/bin/dustctl`.

If you're talking to a daemon managed by `services.dust`, add your
account to the `dust` group so the CLI can read the API token:

```nix
users.users.alice.extraGroups = [ "dust" ];
```

Without this, `dustctl` will report a permission error on
`/var/lib/dust/api_token`. See
[Configuration → NixOS](../configuration.md#nixos) for the full setup.

## Updating dependencies (maintainers)

The flake build depends only on committed lockfiles, so its hashes change
only when one of these does:

| Changed file                                  | Hash to update                                 |
| --------------------------------------------- | ---------------------------------------------- |
| `mix.lock`                                    | `mixFodDeps.hash` in `nix/daemon.nix`, `nix/cli.nix` |
| `apps/dust_bridge/native/tsnet_sidecar/go.sum` | `vendorHash` in `nix/tsnet-sidecar.nix`        |
| `disk_space` version in `mix.lock`            | regenerate `nix/disk_space-Cargo.lock` too      |
| `flake.lock`                                  | usually none; rebuild to check                  |

Set the hash to `lib.fakeHash`, run `nix build .#dust .#dustctl .#tsnet-sidecar`,
and paste the hash Nix reports.

---

**Next:** [Getting Started](../getting-started.md) — first-node setup
walkthrough.
