{
  lib,
  pkgs,
  config,
  ...
}:
with lib;
let
  cfg = config.rhen.ananicy;
in
{
  options.rhen.ananicy.enable = mkEnableOption "ananicy-cpp 自动进程调度优化" // {
    # 桌面默认开启；该目录 magic 文件只注入 desktop 角色主机。
    default = true;
  };

  config = mkIf cfg.enable {
    services.ananicy = {
      enable = true;
      package = pkgs.ananicy-cpp;
      # CachyOS 规则集覆盖游戏/编译器/桌面进程，比 ananicy-cpp 自带的丰富
      rulesProvider = pkgs.ananicy-rules-cachyos;
    };
  };
}
