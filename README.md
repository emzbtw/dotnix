# ❄️ dotnix

My personal, single-machine [NixOS](https://nixos.org) configuration, managed with **flakes**, no Home Manager. A [Umbriel](https://github.com/noctalia-dev/umbriel) + [Noctalia](https://github.com/noctalia-dev/noctalia) Wayland desktop, a fish/kitty daily driver, a CUDA llama.cpp server, and a self-hosted media stack, all declared here.

This isn't meant as a drop-in template: hardware paths, hostnames, and a fair number of opinions are baked in. Feel free to poke around for ideas.

## System

| | |
|---|---|
| **CPU** | AMD Ryzen 5 3600 (6c/12t, single CCD/CCX) |
| **GPU** | NVIDIA GTX 970 (GM204/Maxwell, proprietary `legacy_580`) |
| **RAM** | 16GB |
| **Compositor** | Umbriel (wlroots + SceneFX), Xwayland via xwayland-satellite |
| **Shell (desktop)** | Noctalia v5, with noctalia-greeter as display manager |
| **Shell / Terminal** | fish / kitty |
| **Editor** | Neovim (LazyVim, unmanaged by Nix) + Zed |
| **Kernel** | `linuxPackages_latest`, `scx_lavd` scheduler via `services.scx-loader` |

## Structure

```
.
├── flake.nix / flake.lock
├── configuration.nix          # thin entrypoint, imports modules/
├── hardware-configuration.nix
├── justfile                   # command runner: rebuilds, git shortcuts, search
├── .sops.yaml                 # sops-nix recipient keys (public, safe to commit)
├── keys/
│   └── claude-code.asc        # Claude Code release signing key, pinned by fingerprint
├── secrets/
│   └── secrets.yaml           # sops-encrypted values only
└── modules/
    ├── antigravity-cli.nix          # Google Antigravity CLI (agy), pinned to upstream releases, unsigned
    ├── backup-drive.nix             # external backup drive: mount on plug-in, unmount, reminder, failure alerts
    ├── changedetection-io.nix       # changedetection.io price tracker, desktop alerts through local ntfy
    ├── claude-code.nix              # Claude Code, pinned to signed upstream releases
    ├── desktop.nix                  # gvfs, GTK/Qt integration, theming, fonts
    ├── exile-hub.nix                # exile-hub, Path of Exile companion tools, flake-packaged
    ├── flick.nix                    # flick, the sports TV guide service
    ├── forgejo.nix                  # local Forgejo, restic backups to B2 and an external drive
    ├── gaming.nix                   # Steam, gamemode, Proton-GE, MangoHud
    ├── glance.nix                   # Glance dashboard
    ├── keepassxc.nix                # KeePassXC + database copy to the backup drive
    ├── llama-cpp.nix                # CUDA llama.cpp server + MCP wiring
    ├── luciole.nix                  # Luciole file manager
    ├── neovim.nix                   # Neovim, nix-ld, lua-language-server
    ├── networking.nix               # hostname, NetworkManager, Quad9 DoT, Bluetooth
    ├── nixflix.nix                  # Jellyfin / *arr / SABnzbd / Seerr / Recyclarr
    ├── noctalia.nix                 # Noctalia shell + greeter
    ├── nvidia.nix                   # driver, CUDA capability pin, CUDA cache
    ├── packages.nix                 # system-wide packages
    ├── rclone.nix                   # rclone, cloud remote sync/backup
    ├── reel.nix                     # reel, a Go TUI/CLI for Seerr, flake-packaged
    ├── searxng.nix                  # SearXNG instance, secret key via sops
    ├── secrets.nix                  # sops-nix wiring (age keys, sops.secrets)
    ├── shell.nix                    # fish, kitty, CLI/TUI tools, direnv
    ├── spicetify.nix                # spicetify-nix (Spotify theming)
    ├── syncthing.nix                # Syncthing, syncs files over the LAN
    ├── system.nix                   # boot, kernel, scheduler, locale, audio, user
    ├── umbriel.nix                  # Umbriel compositor + portal
    ├── verba.nix                    # verba, dictation daemon as a user service, flake-packaged
    └── vidicon.nix                  # vidicon, an IPTV player, flake-packaged
```

Modules are organized **by concern, not chronology**: a new setting goes into the module it belongs to, or gets its own file only once that concern is stable.

## Highlights

- **Flakes, no Home Manager.** Kept deliberately simple; complexity gets added only once a workflow has stabilized (YAGNI over structure-for-its-own-sake).
- **Umbriel + Noctalia**, after a KDE Plasma → niri → Hyprland → Umbriel migration. Compositor from a flake input, shell and greeter from nixpkgs. Xwayland is on-demand via `xwayland-satellite` with no configuration beyond the package being present.
- **`nh` + `just`** for the rebuild loop: `just switch` / `test` / `build` map to `nh os switch` / `test` / `build`, plus `upgrade` for bumping flake inputs and git shortcuts (`add`, `commit`, `push`, `diff`, `log`) scoped to this repo.
- **`direnv` + `nix-direnv`** for per-project toolchains. Language tooling lives in each project's own flake `devShell`, not in `packages.nix`, so Go versions can diverge between projects and an agent working in a repo sees only that repo's tools. `nh clean` runs with `--no-direnv` so it doesn't garbage-collect the devShell gcroots.
- **`sops-nix`** for secrets, with separate machine and personal age keys. Encrypts values only, so the repo stays public and human-readable.
- **`nixflix`**: a self-hosted media stack (Jellyfin, Sonarr, Radarr, Prowlarr, SABnzbd, Seerr, Recyclarr), with anime handled by the main Sonarr and Radarr, run direct-play only, since GM204 can't decode 10-bit HEVC. Indexers and quality profiles are declared in Nix and destructively reconciled on activation.
- **`llama-cpp`** built with `cudaSupport`, served on `:8090` in router mode with an MCP server wired in by absolute store path (the hardened unit has no `$PATH`). `cudaCapabilities` pinned to `5.2` so CUDA builds target only this card.
- **Quad9 DNS** over DoT in systemd-resolved, set through `networking.nameservers` as `IP#dns.quad9.net` (resolved needs an IP, and the hostname is checked against the TLS certificate). Quad9 blocks known malware domains; there is no ad blocking at the DNS level.
- **`scx_lavd`** sched_ext scheduler, chosen over `scx_bpfland` for 1%-low focus on a topology-simple CPU paired with a GPU bottleneck.
- **`nixd`** wired into both Neovim and Zed for evaluation-based NixOS option completion and hover docs against this flake's own `nixosConfigurations`.
- **`alejandra`** formatting, enforced at four places: format-on-save in Neovim and Zed, `nfmt` (lists the files that would change, asks before writing), and `just fmt`.

## Workflow

```
just switch     # nh os switch, apply and set as boot default
just test       # nh os test, activate without changing boot default
just build      # nh os build, compile-check only
just boot       # nh os boot, for kernel/initrd changes verified via reboot
just upgrade    # bump all flake inputs, rebuild, --ask before activating
just add / commit / push   # git shortcuts scoped to this repo
```

Run `just --list` (or bare `just`) from the repo for the full, grouped recipe list.

Day to day the landing path is a fish function, `nswitch`, which stages, shows a diff, rebuilds, and only offers a commit prompt after a successful build. `just switch` is the raw iteration primitive by comparison. It doesn't stage, so a brand-new untracked module won't be picked up by it.

## Notes

- `/etc/nixos` is a symlink to this repo, kept for tooling that assumes the default path.
- Public on purpose: nothing here is a secret; actual secrets go through `sops-nix` rather than a private repo.
- Editor configs (Neovim/LazyVim, Zed), fish functions, and the Umbriel `config.toml` all live outside this repo by design.
