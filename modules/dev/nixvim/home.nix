{
  lib,
  config,
  pkgs,
  inputs,
  ...
}:
with lib;
let
  cfg = config.rhen.nixvim;
in
{
  config = mkIf cfg.enable {
    programs.nixvim = {
      enable = true;
      nixpkgs.source = pkgs.path;
    };

    # workspace 级共享 nvim 的编辑器入口（elio / $EDITOR / v 均指向它）
    home.packages = [
      inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.edit
    ];

    # markdown-preview.nvim 的 Dracula 样式（由 plugins.markdown-preview 引用）
    xdg.configFile."markdown-preview/dracula.css".source = ./markdown-preview.css;
  };

  imports = [
    ./core.nix
    ./keymaps.nix
    ./languages.nix
    ./plugins.nix
    ./rime.nix
    ./neovide.nix
    ./ui.nix
  ];
}
