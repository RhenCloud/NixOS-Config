{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.rhen.packages;
in
{
  options.rhen.packages.enable = mkEnableOption "system packages";

  config = mkIf cfg.enable {
    programs.nix-ld.enable = true;

    environment.systemPackages = with pkgs; [
      bat
      cacert
      curl
      fd
      mihomo
      file
      git
      # GnuPG 2.5.x（stable，含 ML-KEM 后量子加密）；见 overlays/gnupg。
      # 不覆盖 pkgs.gnupg 本体以避免 gpgme 依赖链大规模重建。
      gnupg25
      home-manager
      jq
      nix-direnv
      nix-du
      nix-tree
      ntfs3g
      opensc
      pcsc-tools
      yubikey-manager
      sops
      tree
      udisks
      unzip
      usbutils
      vim
      wget
      deploy-rs
      just
    ];
  };
}
