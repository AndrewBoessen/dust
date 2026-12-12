# macOS Install

Install the Dust daemon and `dustctl` CLI on macOS from prebuilt
release binaries. Releases bundle the Erlang runtime and are fully
self-contained — no additional runtime dependencies are required.

Available artifacts on the
[GitHub Releases](https://github.com/AndrewBoessen/dust/releases) page:

| Component | Artifact                           |
| --------- | ---------------------------------- |
| Daemon    | `dust-server-macos-aarch64.tar.gz` |
| CLI       | `dustctl_macos_aarch64`            |

Prebuilt releases are Apple Silicon only. Intel Macs are no longer
supported: GitHub Actions is retiring its last Intel macOS runners in
August 2027, and the release binaries were dropped ahead of that. On an
Intel Mac, build from source instead. Verify each download against the
`SHA256SUMS.txt` included with the release.

## Daemon

```bash
# Download and extract
curl -LO https://github.com/AndrewBoessen/dust/releases/latest/download/dust-server-macos-aarch64.tar.gz
tar -xzf dust-server-macos-aarch64.tar.gz

# Move to a system path
sudo mv dust/bin/dust /usr/local/bin/

# Start the daemon
dust start
```

To install as a launchd agent so it starts on login:

```bash
dustctl daemon install
```

This writes `~/Library/LaunchAgents/com.dust.daemon.plist` and loads it
via `launchctl`. To remove it, run `dustctl daemon uninstall`.

## CLI (`dustctl`)

```bash
# Download the binary (Apple Silicon)
curl -LO https://github.com/AndrewBoessen/dust/releases/latest/download/dustctl_macos_aarch64

# Make it executable and install to a directory on your PATH
chmod +x dustctl_macos_aarch64
sudo mv dustctl_macos_aarch64 /usr/local/bin/dustctl

# macOS may quarantine the binary on first run — remove the quarantine attribute
xattr -d com.apple.quarantine /usr/local/bin/dustctl
```

Verify the install:

```bash
dustctl version
```

---

**Next:** [Getting Started](../getting-started.md) — first-node setup
walkthrough.
