# Dotfiles

Personal configuration for Benjamin's remote Linux environment and Apple Silicon Macs.

The Mac is intentionally a lightweight client rather than the primary development workstation. It runs macOS GUI applications, provides a minimal terminal for SSH and occasional local commands, and uses Cloudflare WARP for SSH access through Cloudflare Access for Infrastructure. The main working environment is a remote VPS, which contains, or will receive, the substantial Linux dotfiles configuration.

The Linux setup remains script-based. macOS uses a flake with nix-darwin and Home Manager, while nix-darwin's Homebrew integration handles graphical applications. Linux can therefore migrate to Home Manager gradually without interrupting the existing setup.

## Layout

```text
.
├── .gitconfig
├── .hushlogin
├── .zshrc
├── AGENTS.md
├── assets/terminal/GitHub Dark.terminal
├── nix
│   ├── flake.lock
│   ├── flake.nix
│   ├── home/benjamin/home.nix
│   └── hosts/macos/darwin.nix
└── scripts
    ├── bootstrap-macos.sh
    ├── install.sh
    └── post-install.sh
```

The macOS Terminal profile lives at `assets/terminal/GitHub Dark.terminal`; the bootstrap imports it through Terminal rather than generating it with Nix.

## macOS

### Assumptions

- Apple Silicon Mac (`aarch64-darwin`)
- macOS user `benjamin`
- Home directory `/Users/benjamin`
- Repository cloned to `/Users/benjamin/.dotfiles`
- Administrator access
- A Mac App Store session for installing MAS applications

The configuration is named `macos` rather than after a specific machine, so the same profile can be reused across compatible Macs.

### First installation

On a new Mac, install the Xcode Command Line Tools first. They provide the
system Git client required to clone this repository:

```bash
xcode-select --install
```

Finish the installation from the macOS dialog, then clone the repository and
run the bootstrap as the normal user:

```bash
git clone https://github.com/dosbenjamin/.dotfiles ~/.dotfiles
~/.dotfiles/scripts/bootstrap-macos.sh
```

Do not run the bootstrap itself with `sudo`. It requests administrator access
when a system-level installation needs it.

The bootstrap is safe to rerun. It:

1. validates macOS, Apple Silicon, the username, and repository path;
2. verifies the Xcode Command Line Tools and requests their installation if missing;
3. obtains administrator access and installs Homebrew if missing;
4. installs Lix if missing;
5. imports the `GitHub Dark` Terminal profile when it is not already installed;
6. applies `nix#macos` with nix-darwin.

If the bootstrap requests the Xcode Command Line Tools (for example, when the
repository was copied rather than cloned), finish their installation and rerun
the bootstrap. Log out and back in after the bootstrap completes so macOS loads
the managed appearance and keyboard settings.

### Applying changes

```bash
sudo -H nix run 'nix-darwin/nix-darwin-26.05#darwin-rebuild' -- \
  switch --flake ~/.dotfiles/nix#macos
```

Pinned inputs are updated automatically every Monday by GitHub Actions. The
workflow validates the updated configuration and opens a pull request only when
`nix/flake.lock` changes. It then squash-merges the validated pull request into
`main`. Squash merging must be enabled in the repository settings. You can also
run the workflow manually on `main` from the Actions tab.

To update pinned inputs locally instead, run:

```bash
cd ~/.dotfiles/nix
nix flake update
```

Review the lock-file diff and evaluate the configuration before switching.

For routine maintenance, Home Manager defines a `macos-update` Zsh alias. It
runs the repository's maintenance script, which first tries to fast-forward the
local repository from its remote. If that pull fails, it warns and asks whether
to continue with the local state. It then applies the Nix inputs pinned by the
repository, upgrades Homebrew and Mac App Store applications, and cleans
obsolete Homebrew downloads and unreachable Nix store paths:

```bash
macos-update
```

### Managed macOS configuration

The configuration uses Home Manager for user-scoped packages and files. nix-darwin handles system integration: Lix and Nix settings, GUI and Mac App Store applications, fonts, and macOS defaults. The resulting macOS environment is intentionally minimal rather than a full local development setup.

Home Manager keeps the terminal environment deliberately small:

- Zsh with no framework, theme, or third-party plugins;
- `$HOME/.local/bin` on `PATH`;
- Codex and `mas` as the current contents of `home.packages`;
- an empty `.hushlogin` generated independently of the legacy file;
- no dependency on the legacy `.zshrc`, `.gitconfig`, or `.hushlogin` files.

Cloudflare WARP provides connectivity to the VPS through Access for Infrastructure, while the native SSH client connects without a client-side proxy command. Codex is retained for occasional use on the Mac; this does not make macOS a local development workstation. Git, curl, and SSH come from macOS/Xcode Command Line Tools and are sufficient for bootstrap and occasional local use.

nix-darwin manages Lix, flakes, JetBrains Mono, Dock and Finder preferences,
dark mode, keyboard repeat, spelling/capitalization preferences, screenshots,
and the Terminal profile name. The keyboard repeat delay is 15 and its repeat
rate is 2 in macOS preference units; appearance and keyboard defaults require
logging out and back in before all applications observe them.

The built-in nix-darwin Linux builder runs a local NixOS virtual machine for
`aarch64-linux` builds. It starts automatically after applying the configuration.

Homebrew installs the `mole` formula and these casks:

```text
battle-net             chatgpt            cloudflare-warp
curseforge             discord            figma
google-chrome          league-of-legends  linearmouse
minecraft              nvidia-geforce-now rode-connect
steam                  teamviewer         visual-studio-code
```

The Mac App Store entries are Numbers, Telegram, and WhatsApp. During activation,
nix-darwin removes undeclared Homebrew taps, formulae, and casks. Casks are removed
with `zap`, including their associated files when supported by the cask. Manual
Homebrew commands do not auto-update, and `brew bundle` uses the Brewfile generated
by nix-darwin. Homebrew Bundle cannot automatically remove undeclared Mac App Store
applications.

The screenshot directory is `/Users/benjamin/Pictures/Screenshots`. Home Manager creates it when necessary.

### Terminal profile

The bootstrap imports `assets/terminal/GitHub Dark.terminal` when a profile named `GitHub Dark` is not already installed. Terminal derives that profile name from the filename. The nix-darwin configuration then selects it as Terminal's default and startup profile. Existing profiles are left untouched.

### Deploying the homelab Raspberry Pi

Home Manager exposes `nixos-rebuild` at `~/.local/bin/nixos-rebuild`.
The wrapper runs `nixos-rebuild-ng` from the `nixpkgs` input pinned by the
homelab flake. The checkout defaults to `~/homelab`. Set `HOMELAB_DIR` if
it lives elsewhere.

Set `PI_HOST` to the current address of the Pi and keep its provisioning
key in `~/.ssh/homelab_pi_provisioning`.
The deployment requires the separate Pi bootstrap that enables remote Nix
store imports for `@wheel`, and the commands assume passwordless sudo on the Pi.

```bash
export NIX_SSHOPTS="-i $HOME/.ssh/homelab_pi_provisioning -o IdentitiesOnly=yes"
nixos-rebuild switch --flake "${HOMELAB_DIR:-$HOME/homelab}#homelab-pi" \
  --target-host "benjamin@${PI_HOST:?Set PI_HOST to the Pi address}" --elevate=sudo --no-reexec
nixos-rebuild switch --rollback --target-host "benjamin@${PI_HOST:?Set PI_HOST to the Pi address}" --elevate=sudo
```

## Linux

The existing workflow is preserved:

```bash
bash ~/.dotfiles/scripts/install.sh
bash ~/.dotfiles/scripts/post-install.sh
```

`install.sh` links the legacy root `.zshrc`, `.gitconfig`, and `.hushlogin` files, installs Oh My Zsh and its existing plugins, and changes the login shell. These files are Linux-only and are not consumed by the macOS configuration. `post-install.sh` is destructive by design: it removes existing Bash configuration, cloud-init marker files, shell history, and `~/.ssh/authorized_keys`. Review it before running it.

Both scripts refuse to run outside Linux. They will remain available until a separate, progressive Home Manager migration replaces their responsibilities.

## Validation

From the repository root:

```bash
bash -n scripts/install.sh scripts/post-install.sh scripts/bootstrap-macos.sh
nix --extra-experimental-features 'nix-command flakes' flake check path:./nix --no-build
nix --extra-experimental-features 'nix-command flakes' eval --raw \
  path:./nix#darwinConfigurations.macos.config.system.build.toplevel.drvPath
git diff --check
```

The dependency update workflow updates the repository's pinned inputs. Applying
those updates to a Mac remains a separate step.
