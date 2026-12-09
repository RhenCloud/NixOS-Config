{ lib, options, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.rhen = {
    user = {
      name = mkOption {
        type = types.str;
        default = "rhencloud";
      };
      fullName = mkOption {
        type = types.str;
        default = "RhenCloud";
      };
      email = mkOption {
        type = types.str;
        default = "i@rhen.cloud";
      };
      signingKey = mkOption {
        type = types.str;
        default = "0xD785272010032875";
      };
    };

    host = {
      name = mkOption {
        type = types.str;
        default = "nixos-desktop";
      };
      system = mkOption {
        type = types.str;
        default = "x86_64-linux";
      };
    };

    domain = mkOption {
      type = types.str;
      default = "rhen.cloud";
    };

    stateVersion = mkOption {
      type = types.str;
      default = "27.05";
    };

    editor = mkOption {
      type = types.str;
      default = "edit";
    };

    terminal = mkOption {
      type = types.str;
      default = "kitty";
    };

    browser = {
      default = mkOption {
        type = types.str;
        default = "zen";
      };
    };

    isDesktop = mkOption {
      type = types.bool;
      default = false;
      description = "是否为桌面系统（控制是否加载桌面端 home-manager 模块）";
    };

    homeManager = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "是否由 NixOS 系统模块集成 home-manager（服务器可关闭，改用 deploy-rs 独立部署）";
      };
    };
  };

  # 向后兼容别名，保留 my 作为 rhen 的别名
  options.my = options.rhen;
}
