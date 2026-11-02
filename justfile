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

# fetch a Helium release (default: latest), verify its signature, and bump modules/helium.nix
[group('packages')]
update-helium version="":
    #!/usr/bin/env bash
    set -euo pipefail
    fpr=BE677C1989D35EAB2C5F26C9351601AD01D6378E
    version="{{version}}"
    if [ -z "$version" ]; then
        version=$(curl -fsSL https://api.github.com/repos/imputnet/helium-linux/releases/latest | jq -r .tag_name)
    fi
    if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
        echo "unexpected version string: $version" >&2
        exit 1
    fi
    current=$(sed -n 's/^ *version = "\(.*\)";$/\1/p' modules/helium.nix)
    if [ "$version" = "$current" ]; then
        echo "helium is already at $version"
        exit 0
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    url=https://github.com/imputnet/helium-linux/releases/download/$version/helium-$version-x86_64_linux.tar.xz
    curl -fsSL -o "$tmp/helium.tar.xz" "$url"
    curl -fsSL -o "$tmp/helium.tar.xz.asc" "$url.asc"
    mkdir -m 700 "$tmp/gnupg"
    nix shell nixpkgs#gnupg -c gpg --homedir "$tmp/gnupg" --quiet --import keys/helium.asc
    # VALIDSIG's last field is the primary key fingerprint; require the pinned one.
    if ! nix shell nixpkgs#gnupg -c gpg --homedir "$tmp/gnupg" --status-fd 1 --verify "$tmp/helium.tar.xz.asc" "$tmp/helium.tar.xz" 2>/dev/null \
        | grep -q "^\[GNUPG:\] VALIDSIG .* $fpr$"; then
        echo "signature check failed for $version, modules/helium.nix left unchanged" >&2
        exit 1
    fi
    hash=$(nix hash file --sri "$tmp/helium.tar.xz")
    sed -i \
        -e "s|^\( *version = \)\"$current\";|\1\"$version\";|" \
        -e "s|^\( *hash = \)\"sha256-[^\"]*\";|\1\"$hash\";|" \
        modules/helium.nix
    echo "helium $current -> $version (signature OK), review with: git diff modules/helium.nix"
