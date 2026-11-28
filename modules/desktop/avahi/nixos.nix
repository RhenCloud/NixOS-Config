{ config, lib, ... }:
{
  options.rhen.avahi.enable = lib.mkEnableOption "Avahi mDNS";
  config = lib.mkIf config.rhen.avahi.enable {
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      # 新版写法：publish.enable / publish.userServices 已废弃，
      # 改由 settings.publish 下的反向开关控制（false = 保持发布）。
      settings.publish = {
        disable-publishing = false;
        disable-user-service-publishing = false;
        publish-addresses = true;
      };
    };
  };
}
