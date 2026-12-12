{ lib
, buildGoModule
}:

# Builds the Tailscale `tsnet` sidecar that the Dust daemon spawns as a
# separate OS process. The daemon's `dust_bridge` app expects the binary
# in its priv directory; the consumer derivation (daemon.nix) is
# responsible for placing it there.
#
# `vendorHash` only changes when go.sum changes: set it to `lib.fakeHash`,
# run `nix build .#tsnet-sidecar`, and paste the hash it reports.
buildGoModule {
  pname = "dust-tsnet-sidecar";
  version = lib.trim (builtins.readFile ../VERSION);

  src = ../apps/dust_bridge/native/tsnet_sidecar;

  vendorHash = "sha256-iOTgl8BZkLYqSa/Dm4QSDMGSaOMXtnmJ8TbmN6GyFfw=";

  # tsnet doesn't need CGO; matches the Windows build instruction in README.
  env.CGO_ENABLED = "0";

  # Go 1.27 enables the jsonv2 experiment by default, which makes the
  # vendored go-json-experiment/json alias the stdlib encoding/json/v2 —
  # whose API no longer matches (no SkipFunc / DiscardUnknownMembers).
  # Opt out so the package uses its own implementation.
  env.GOEXPERIMENT = "nojsonv2";

  # buildGoModule names the binary after the Go module (`dust_sidecar`),
  # but Dust.Bridge launches it as `tsnet_sidecar`. Rename it here so the
  # daemon derivation can copy from a stable path.
  postInstall = ''
    mv $out/bin/dust_sidecar $out/bin/tsnet_sidecar
  '';

  meta = with lib; {
    description = "Tailscale tsnet sidecar for the Dust daemon";
    license = licenses.asl20;
    platforms = platforms.unix ++ platforms.windows;
    mainProgram = "tsnet_sidecar";
  };
}
