{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.rhen.elio;
  tomlFormat = pkgs.formats.toml { };
  # 由 overlays/elio 注入：上游 flake 包 + sqlite buildInput 修复
  elio-pkg = pkgs.elio;
in
{
  options.rhen.elio = {
    enable = mkEnableOption "elio terminal file manager";
  };

  config = mkIf cfg.enable {
    home.packages = [
      elio-pkg
    ]
    ++ (with pkgs; [
      # 可选预览增强工具
      poppler-utils # PDF
      ffmpeg-headless # 媒体元数据与缩略图（headless 避免服务器引入 X11 依赖）
      resvg # SVG
      _7zz # 更多压缩格式、漫画与 RAR
    ]);

    xdg.configFile = {
      "elio/config.toml".source = tomlFormat.generate "elio-config" {
        ui = {
          show_hidden = true;
          folders_first = true;
        };

        portal.terminal = "kitty";

        places = {
          show_devices = true;
          entries = [
            "home"
            "desktop"
            "documents"
            "downloads"
            "pictures"
            "music"
            "videos"
            {
              title = "Project";
              path = "~/Project";
              icon = "󰚝";
            }
            "root"
            "trash"
          ];
        };

        # 文本/代码/配置统一走终端 nvim。这里写死 `edit` 而不是 `$EDITOR`：
        # elio 由长期存活的 herdr server 启动，其环境里的 $EDITOR 可能是切换前
        # 的旧值（如 vim/code），写死才能保证一定走 workspace 级共享实例。
        open.rules = [
          {
            type = [
              "text"
              "code"
              "config"
            ];
            command = "edit";
            terminal = true;
          }
          {
            type = "image";
            command = "gwenview";
          }
        ];

        goto.entries = [
          "top"
          {
            builtin = "downloads";
            key = "D";
          }
          "home"
          "config"
          "trash"
          {
            title = "Project";
            path = "~/Project";
            key = "P";
          }
          {
            title = "tmp";
            path = "/tmp";
            key = "T";
          }
          {
            title = "repo root";
            command = "git rev-parse --show-toplevel";
            key = "r";
          }
        ];
      };

      # Dracula 配色，只覆盖与默认主题的差异项
      # https://draculatheme.com/contribute#color-palette
      "elio/theme.toml".source = tomlFormat.generate "elio-theme" {
        palette = {
          bg = "#282a36";
          chrome = "#21222c";
          chrome_alt = "#1e1f29";
          chip_text = "#282a36";
          panel = "#282a36";
          panel_alt = "#242530";
          surface = "#343746";
          elevated = "#44475a";
          border = "#44475a";
          text = "#f8f8f2";
          muted = "#6272a4";
          colored_names = false;
          accent = "#bd93f9";
          accent_soft = "#3a3653";
          accent_text = "#f8f8f2";
          selected_bg = "#44475a";
          selected_border = "#bd93f9";
          selection_bar = "#ffb86c";
          yank_bar = "#50fa7b";
          cut_bar = "#ff5555";
          progress_bar = "#8be9fd";
          trash_bar = "#ff5555";
          restore_bar = "#8be9fd";
          sidebar_active = "#44475a";
          button_bg = "#21222c";
          button_disabled_bg = "#1e1f29";
          path_bg = "#21222c";
        };

        preview.code = {
          fg = "#f8f8f2";
          bg = "#21222c";
          selection_bg = "#44475a";
          selection_fg = "#f8f8f2";
          caret = "#f8f8f2";
          line_highlight = "#343746";
          line_number = "#6272a4";
          comment = "#6272a4";
          string = "#f1fa8c";
          constant = "#bd93f9";
          keyword = "#ff79c6";
          function = "#50fa7b";
          type = "#8be9fd";
          parameter = "#ffb86c";
          tag = "#ff79c6";
          operator = "#ff79c6";
          macro = "#50fa7b";
          invalid = "#ff5555";
        };

        classes = {
          directory.color = "#8be9fd";
          symlink_directory.color = "#8be9fd";
          broken_symlink.color = "#ff5555";
          code.color = "#50fa7b";
          config.color = "#bd93f9";
          document.color = "#f1fa8c";
          license.color = "#ffb86c";
          image.color = "#ff79c6";
          audio.color = "#ffb86c";
          video.color = "#ff5555";
          archive.color = "#ffb86c";
          font.color = "#bd93f9";
          data.color = "#50fa7b";
          file.color = "#f8f8f2";
        };
      };
    };

    # XDG FileChooser portal 后端元数据，等价于 `elio portal enable` 写出的两个文件，
    # 但由 home-manager 声明式管理；路由（哪个桌面会话用 elio）在 NixOS 侧
    # xdg.portal.config 里声明。
    xdg.dataFile = {
      "xdg-desktop-portal/portals/elio.portal".text = ''
        [portal]
        DBusName=io.github.elio_fm.elio.Portal
        Interfaces=org.freedesktop.impl.portal.FileChooser;
      '';
      "dbus-1/services/io.github.elio_fm.elio.Portal.service".text = ''
        [D-BUS Service]
        Name=io.github.elio_fm.elio.Portal
        Exec=${elio-pkg}/bin/elio --portal-service
      '';
    };

    # cd-on-exit 的 fish 包装函数，等价于 `elio shell install` 生成的脚本，
    # 但由 home-manager 声明式管理；fish 未启用时自动跳过。
    programs.fish.functions.elio = mkIf config.programs.fish.enable {
      description = "elio 文件管理器（退出时 shell 跟随 cd）";
      body = ''
        switch "$argv[1]"
            case shell portal '-*'
                ${elio-pkg}/bin/elio $argv
                return $status
        end

        for arg in $argv
            switch "$arg"
                case --chooser-file '--chooser-file=*'
                    ${elio-pkg}/bin/elio $argv
                    return $status
            end
        end

        set -l tmp (mktemp -t "elio-cwd.XXXXXX")
        or return

        ${elio-pkg}/bin/elio --cwd-file "$tmp" $argv
        set -l status_code $status

        if test -s "$tmp"
            set -l cwd (string collect < "$tmp")
            rm -f "$tmp"
            if test -n "$cwd"; and test "$cwd" != "$PWD"; and test -d "$cwd"
                cd "$cwd"; or return $status
            end
        else
            rm -f "$tmp"
        end

        return $status_code
      '';
    };
  };
}
