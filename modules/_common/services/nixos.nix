{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.rhen.services;
in
{
  options.rhen.services.enable = mkEnableOption "system services";

  config = mkIf cfg.enable {
    # honk 与 mihomo 均为透明代理，同时启用必然冲突；启用 honk 时默认关闭 mihomo，
    # 仍可用 mkForce 覆盖（不建议）。
    rhen.services.mihomo = {
      enable = mkDefault (!config.rhen.services.honk.enable);
      ebpf = true;
      extraListeners = [
        {
          name = "browser";
          type = "mixed";
          port = 7891;
          listen = "127.0.0.1";
        }
      ];
    };

    # 本地 DoH 解析器：系统 DNS 由它接管，避免 mihomo DNS 回环与明文投毒
    rhen.services.dnscryptProxy.enable = true;

    # zstd 压缩算法相比默认 lzo-rle 压缩率更高，桌面/服务器通用；
    # memoryPercent 默认 50%，小内存 VPS（hd-sg-1/yc-hk-1）靠主机配置覆盖。
    zramSwap = {
      enable = true;
      algorithm = "zstd";
    };

    hardware.gpgSmartcards.enable = true;

    networking = {
      firewall.enable = false;
      networkmanager.enable = true;
    };

    services = {
      mihomo = {
        enable = mkDefault (!config.rhen.services.honk.enable);
        configFile = "/etc/mihomo/config.yaml";
        tunMode = true;
        webui = pkgs.metacubexd;
      };
      openssh = {
        enable = true;
        settings = {
          PermitRootLogin = "no";
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          MaxAuthTries = 3;
          MaxSessions = 10;
          LoginGraceTime = 30;
        };
      };
      pcscd = {
        enable = true;
        plugins = [ pkgs.ccid ];
      };
      udev.extraRules = ''
        ACTION=="add", SUBSYSTEMS=="usb", ATTRS{idVendor}=="303a", ATTRS{idProduct}=="0030", GROUP="pcscd", MODE="0660", TAG+="uaccess"
      '';
      printing.enable = true;
      udisks2.enable = true;
      # 多核机器的硬件中断均衡，避免所有 IRQ 挤在 CPU0
      irqbalance.enable = true;
      dbus = {
        enable = true;
        implementation = "dbus";
      };
    };

    systemd.services.mihomo.serviceConfig = {
      User = "root";
      Group = "root";
      DynamicUser = lib.mkForce false;
      StateDirectory = lib.mkForce "mihomo";
      StateDirectoryMode = lib.mkForce "0755";
    };

    security.polkit.enable = true;

    security.wrappers.pkexec = {
      source = "${lib.getBin pkgs.polkit}/bin/pkexec";
      enable = lib.mkForce true;
      owner = "root";
      group = "root";
      setuid = true;
    };
  };
}
