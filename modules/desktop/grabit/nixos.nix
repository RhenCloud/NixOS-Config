{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
with lib;
let
  cfg = config.rhen.grabit;
in
{
  options.rhen.grabit.enable = mkEnableOption "grabit 截图/录屏/OCR 工具";

  config = mkIf cfg.enable {
    # grabit 上游 flake 只提供 package（无 nixos/home module），直接装包。
    # wrapProgram 已注入 ffmpeg/tesseract/translate-shell/xdg-utils 运行时依赖。
    environment.systemPackages = [
      inputs.grabit.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
