host := "nixos"

default:
    @just --list --unsorted

# --- nixos ---

# check the configuration builds without switching
[group('nixos')]
build:
    nh os build .#{{host}}

# activate without setting as the boot default
[group('nixos')]
test:
    nh os test .#{{host}}

# activate and set as boot default
[group('nixos')]
switch:
    nh os switch .#{{host}}

# build and set as next boot default without activating (boot/kernel/initrd changes — verify via reboot, not switch)
[group('nixos')]
boot:
    nh os boot .#{{host}}

# run flake checks
[group('nixos')]
check:
    nix flake check

# format the tree with alejandra
[group('nixos')]
fmt:
    alejandra .

# update flake inputs
[group('nixos')]
update:
    nix flake update

# update all flake inputs and switch, with confirmation before activating
[group('nixos')]
upgrade:
    nh os switch --update --ask

# update a single flake input and switch, with confirmation before activating
[group('nixos')]
upgrade-input name:
    nh os switch --update-input {{name}} --ask

# roll back to the previous generation
[group('nixos')]
rollback:
    nh os rollback

# search nixpkgs for a package
[group('nixos')]
search query:
    nh search {{query}}

# search NixOS/Home Manager options
[group('nixos')]
options query:
    nh search options {{query}}

# garbage collect
[group('nixos')]
clean:
    nh clean all --no-direnv

# --- git ---

# git add
[group('git')]
add:
    git add -A

# git commit
[group('git')]
commit message:
    git commit -m "{{message}}"

# git push
[group('git')]
push:
    git push

# git status
[group('git')]
status:
    git status

# git diff
[group('git')]
diff:
    git diff

# git log
[group('git')]
log:
    git log --oneline --graph -20

# git show
[group('git')]
show:
    git show --stat HEAD

# --- packages ---

# fetch a Claude Code release manifest (default: latest), verify its signature, and bump modules/claude-code.nix
[group('packages')]
update-claude-code version="":
    #!/usr/bin/env bash
    set -euo pipefail
    fpr=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
    base=https://downloads.claude.ai/claude-code-releases
    version="{{version}}"
    if [ -z "$version" ]; then
        version=$(curl -fsSL "$base/latest")
    fi
    if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
        echo "unexpected version string: $version" >&2
        exit 1
    fi
    current=$(sed -n 's/^ *version = "\(.*\)";$/\1/p' modules/claude-code.nix)
    if [ "$version" = "$current" ]; then
        echo "claude-code is already at $version"
        exit 0
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL -o "$tmp/manifest.json" "$base/$version/manifest.zst.json"
    curl -fsSL -o "$tmp/manifest.json.sig" "$base/$version/manifest.zst.json.sig"
    mkdir -m 700 "$tmp/gnupg"
    nix shell nixpkgs#gnupg -c gpg --homedir "$tmp/gnupg" --quiet --import keys/claude-code.asc
    # VALIDSIG's last field is the primary key fingerprint; require the pinned one.
    if ! nix shell nixpkgs#gnupg -c gpg --homedir "$tmp/gnupg" --status-fd 1 --verify "$tmp/manifest.json.sig" "$tmp/manifest.json" 2>/dev/null \
        | grep -q "^\[GNUPG:\] VALIDSIG .* $fpr$"; then
        echo "signature check failed for $version, modules/claude-code.nix left unchanged" >&2
        exit 1
    fi
    # The signed manifest must name the version we asked for, so an old signed manifest can't be passed off as new.
    if [ "$(jq -r .version "$tmp/manifest.json")" != "$version" ]; then
        echo "manifest version does not match $version" >&2
        exit 1
    fi
    binary=$(jq -r '.platforms["linux-x64"].binary' "$tmp/manifest.json")
    checksum=$(jq -r '.platforms["linux-x64"].checksum' "$tmp/manifest.json")
    if [ "$binary" != "claude.zst" ] || ! [[ "$checksum" =~ ^[0-9a-f]{64}$ ]]; then
        echo "unexpected linux-x64 entry: binary=$binary checksum=$checksum" >&2
        exit 1
    fi
    sed -i \
        -e "s|^\( *version = \)\"$current\";|\1\"$version\";|" \
        -e "s|^\( *checksum = \)\"[0-9a-f]*\";|\1\"$checksum\";|" \
        modules/claude-code.nix
    echo "claude-code $current -> $version (signature OK), review with: git diff modules/claude-code.nix"

# fetch an Antigravity CLI release manifest (default: latest, unsigned) and bump modules/antigravity-cli.nix
[group('packages')]
update-antigravity-cli version="":
    #!/usr/bin/env bash
    set -euo pipefail
    base=https://storage.googleapis.com/antigravity-public/antigravity-cli
    version="{{version}}"
    if [ -z "$version" ]; then
        version=$(curl -fsSL "$base/latest")
    fi
    if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
        echo "unexpected version string: $version" >&2
        exit 1
    fi
    current=$(sed -n 's/^ *version = "\(.*\)";$/\1/p' modules/antigravity-cli.nix)
    if [ "$version" = "$current" ]; then
        echo "antigravity-cli is already at $version"
        exit 0
    fi
    manifest=$(curl -fsSL "$base/$version/manifest.json")
    if [ "$(jq -r .version <<<"$manifest")" != "$version" ]; then
        echo "manifest version does not match $version" >&2
        exit 1
    fi
    url=$(jq -r '.platforms["linux-x64"].url' <<<"$manifest")
    sha512=$(jq -r '.platforms["linux-x64"].sha512' <<<"$manifest")
    # The URL has a build ID after the version, so it can't be derived from the version alone.
    if ! [[ "$url" =~ ^"$base/$version-"[0-9]+/linux-x64/cli_linux_x64\.tar\.gz$ ]] || ! [[ "$sha512" =~ ^[0-9a-f]{128}$ ]]; then
        echo "unexpected linux-x64 entry: url=$url sha512=$sha512" >&2
        exit 1
    fi
    sed -i \
        -e "s|^\( *version = \)\".*\";|\1\"$version\";|" \
        -e "s|^\( *url = \)\".*\";|\1\"$url\";|" \
        -e "s|^\( *sha512 = \)\".*\";|\1\"$sha512\";|" \
        modules/antigravity-cli.nix
    echo "antigravity-cli $current -> $version (unsigned manifest), review with: git diff modules/antigravity-cli.nix"
