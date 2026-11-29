{
  lib,
  pkgs,
  config,
  inputs,
  ...
}:
with lib;
let
  cfg = config.rhen.hmBasePackages;

  # emote 退出时 GDK 写剪贴板会触发断管道警告，压制无影响的 stderr
  emote-wrapped = pkgs.writeShellApplication {
    name = "emote";
    runtimeInputs = [ pkgs.emote ];
    text = "exec ${lib.getExe pkgs.emote} \"$@\" 2>/dev/null";
  };

  # 上游 nixpkgs 的 splayer-next buildInputs 有 openssl 但没 aws-lc，
  # 在 AWS_LC_SYS_USE_SYSTEM=1 下会因找不到系统 AWS-LC 而构建失败。
  splayer-next = pkgs.splayer-next.overrideAttrs (old: {
    buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.aws-lc ];
  });
in
{
  options.rhen.hmBasePackages.enable = mkEnableOption "base desktop packages";
  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      awww
      waypaper
      # dms-shell
      # linux-wallpaperengine
      waylyrics
      hyprpolkitagent
      clipse
      kdePackages.dolphin
      kdePackages.dolphin-plugins
      kdePackages.kservice
      # 提供 KDE webp 图像格式插件，让 dolphin 能生成 webp 缩略图
      kdePackages.kimageformats
      shared-mime-info
      xdg-utils

      slurp
      grim
      satty
      inputs.niri-shot.packages.${pkgs.stdenv.hostPlatform.system}.default
      shutter

      playerctl

      wl-clipboard
      cliphist
      # copyq
      # nwg-clipman

      krita
      kdePackages.gwenview

      hyfetch

      # thunar
      # thunar-volman
      # thunar-vcs-plugin
      # thunar-archive-plugin
      # thunar-media-tags-plugin
      # gvfs
      kdePackages.ark
      rar

      localsend
      # moonlight-qt

      splayer-next

      kid3

      mission-center
      wayfreeze

      # emote-wrapped
    ];
  };
}
