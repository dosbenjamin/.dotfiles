{
  config,
  lib,
  pkgs,
  ...
}:

{
  home = {
    username = "benjamin";
    homeDirectory = "/Users/benjamin";
    stateVersion = "26.05";

    packages = with pkgs; [
      codex
      mas
    ];
    sessionPath = [ "$HOME/.local/bin" ];

    file.".hushlogin".text = "";
    file.".local/bin/nixos-rebuild".source = lib.getExe (pkgs.writeShellApplication {
      name = "nixos-rebuild";
      text = ''
        homelab_dir="$(cd -- "''${HOMELAB_DIR:-$HOME/homelab}" && pwd -P)" || exit 1
        if [[ ! -f "$homelab_dir/flake.nix" || ! -f "$homelab_dir/flake.lock" ]]; then
          printf 'nixos-rebuild: flake.nix and flake.lock are required in %s\n' "$homelab_dir" >&2
          exit 1
        fi

        exec nix --extra-experimental-features 'nix-command flakes' shell \
          --no-update-lock-file --inputs-from "$homelab_dir" \
          'nixpkgs#nixos-rebuild-ng' --command nixos-rebuild "$@"
      '';
    });
  };

  programs.ssh = {
    enable = true;
    package = null;
    enableDefaultConfig = false;
    settings.homelab-pi = {
      HostName = "192.168.0.59";
      User = "benjamin";
      IdentityFile = "~/.ssh/homelab_pi_provisioning";
      IdentitiesOnly = true;
    };
  };

  programs.zsh = {
    enable = true;
    shellAliases.macos-update = "bash ~/.dotfiles/scripts/update-macos.sh";
  };

  home.activation.createScreenshotsDirectory = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD mkdir -p "${config.home.homeDirectory}/Pictures/Screenshots"
  '';
}
