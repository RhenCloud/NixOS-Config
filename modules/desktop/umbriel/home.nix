{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
with lib;
let
  cfg = config.rhen.hm-umbriel;
in
{
  options.rhen.hm-umbriel.enable = mkEnableOption "Umbriel (Home Manager)";

  config = mkIf cfg.enable {
    programs.umbriel = {
      enable = true;
      settings = ./umbriel/config.toml;
    };

    # sleepy-token 密钥统一在 modules/desktop/sleepy/home.nix 声明
    sops.templates."umbra.toml" = {
      mode = "0400";
      content = ''
        [umbra.plugins]
        fcitx5 = true
        sleepy = true

        [sleepy]
        server_url = "https://sleepy.rhen.cloud"
        device_id = "nixos-desktop"
        device_name = "NixOS Desktop"
        token = "${config.sops.placeholder."sleepy-token"}"
        secret = ""
        prefer_app_id = false

        media_process_name = "splayer|musicfox"
        media_device_id = "nixos-desktop-media"
        media_device_name = "NixOS-Desktop Media"
        media_poll_interval = 5

        [[fcitx5]]
        app_id = "zen"
        input_mode = "english"

        [[fcitx5]]
        app_id = "kitty"
        input_mode = "english"

        [[fcitx5]]
        app_id = "code"
        input_mode = "english"

        [[fcitx5]]
        app_id = "QQ"
        input_mode = "chinese"

        [[fcitx5]]
        app_id = "wechat"
        input_mode = "chinese"

        [[fcitx5]]
        app_id = "vesktop"
        input_mode = "chinese"

        [[fcitx5]]
        app_id = "dev.zed.Zed"
        input_mode = "english"

        [[fcitx5]]
        app_id = ".Dorion-wrapped"
        input_mode = "chinese"
      '';
    };

    xdg.configFile = {
      # umbra 只读配置文件，运行时不写入，可用 out-of-store symlink
      "umbriel/umbra.toml".source =
        config.lib.file.mkOutOfStoreSymlink
          config.sops.templates."umbra.toml".path;
    };

    # 不用上游 HM 模块的 systemd service：
    # umbra 由 Umbriel 的 autostart 拉起（见 umbriel/config.toml），
    # 与 piri 经 autostart.kdl 启动保持一致；service 与 autostart 同时启用
    # 会导致两个 daemon 重复执行 fcitx5 切换 / sleepy 上报。
    home.packages = [
      inputs.umbra.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
