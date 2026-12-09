{
  lib,
  pkgs,
  config,
  ...
}:
with lib;
let
  cfg = config.rhen.hmScreenshot;
in
{
  options.rhen.hmScreenshot.enable = mkEnableOption "screenshot tools";
  config = mkIf cfg.enable {
    services.flameshot = {
      enable = true;
      package = pkgs.flameshot.override { enableWlrSupport = true; };
      # flameshot v15 起移除了 useGrimAdapter（grim 适配器已删除），
      # Wayland 截图走 portal/wlr 协议，无需额外配置。
      settings = {
        General = {
          showDesktopNotification = false;
          showStartupLaunchMessage = false;
        };
      };
    };

    programs.satty = {
      enable = true;
      settings = {
        general = {
          output-filename = "~/Pictures/Screenshots/Screenshot-%Y-%m-%d_%H:%M:%S.png";
        };
      };
    };
  };
}
