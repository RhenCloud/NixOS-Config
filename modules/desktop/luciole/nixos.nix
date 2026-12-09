{
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.rhen.luciole;
in
{
  options.rhen.luciole.enable = mkEnableOption "Luciole Wayland 文件管理器";

  config = mkIf cfg.enable {
    programs.luciole.enable = true;

    # luciole 实现 org.freedesktop.impl.portal.FileChooser，注册为 portal 后端，
    # 配合 modules/_common/xdg/nixos.nix 中的 FileChooser = [ "luciole" "gtk" ] 路由
    xdg.portal.extraPortals = lib.optional (
      config.programs.luciole.package != null
    ) config.programs.luciole.package;
  };
}
