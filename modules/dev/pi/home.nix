{
  config,
  lib,
  pkgs,
  inputs,
  snowveil,
  ...
}:
with lib;
let
  cfg = config.rhen.pi;

  # 各 provider 对应的推荐默认模型
  providerDefaultModels = {
    "voidswitch" = "deepseek-v4.1-flash";
    "chibang-claude" = "claude-opus-5-5";
    "chibang-codex" = "gpt-5.6-terra";
    "chibang-cn" = "glm-5.3-flash";
  };

  effectiveDefaultModel =
    if cfg.defaultModel != null then
      cfg.defaultModel
    else
      providerDefaultModels.${cfg.defaultProvider} or "ds-7031";
in
{
  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      pi-coding-agent
      inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.pi-models
      rtk
      bubblewrap
      socat
      wakatime-cli
    ];

    sops.secrets = {
      "opencode-voidswitch-api-key" = snowveil.sops.secret { source = "common"; };
      "chibang-codex-api-key" = snowveil.sops.secret { source = "common"; };
      "chibang-claude-api-key" = snowveil.sops.secret { source = "common"; };
      "chibang-cn-api-key" = snowveil.sops.secret { source = "common"; };
      "cb-cpa-api-key" = snowveil.sops.secret { source = "common"; };
      "github-token" = snowveil.sops.secret { source = "common"; };
      "idcjk-api-key" = snowveil.sops.secret { source = "common"; };
    };

    home.file.".pi/agent/APPEND_SYSTEM.md".source = ./APPEND_SYSTEM.md;

    # models.json 是运行时文件：模型列表由 pi-models 从各 provider 的 /v1/models
    # 同步，Nix 只在文件不存在（或仍是旧的只读软链）时播种，不覆盖运行时改动。
    home.activation.piModels = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      target="$HOME/.pi/agent/models.json"
      if [ -L "$target" ] || [ ! -e "$target" ]; then
        run rm -f "$target"
        run mkdir -p "$(dirname "$target")"
        run cp -f ${./models.seed.json} "$target"
        run chmod u+w "$target"
      fi
    '';

    sops.templates."pi/mcp-adapter.json" = {
      mode = "0400";
      content = builtins.toJSON {
        settings = {
          hostConfigDiscovery = "off";
        };
        mcpServers = {
          chrome-devtools = {
            command = "npx";
            args = [
              "-y"
              "chrome-devtools-mcp@latest"
              "--executablePath=${pkgs.google-chrome}/bin/google-chrome-stable"
              "--headless=true"
            ];
          };
          github = {
            url = "https://api.githubcopilot.com/mcp/";
            headers.Authorization = "Bearer ${config.sops.placeholder."github-token"}";
            oauth = false;
          };
          nixos = {
            command = "uvx";
            args = [ "mcp-nixos" ];
          };
          playwright = {
            command = "npx";
            args = [
              "-y"
              "@playwright/mcp@latest"
              "--browser"
              "chromium"
              "--executable-path"
              "${pkgs.chromium}/bin/chromium"
              "--headless"
            ];
          };
          logoloom = {
            command = "npx";
            args = [
              "-y"
              "@mcpware/logoloom"
            ];
          };
          idcjk = {
            url = "https://api.idcjk.com/api/v1/mcp";
            headers.Authorization = "Bearer ${config.sops.placeholder."idcjk-api-key"}";
          };
        };
      };
    };

    home.file.".pi/agent/mcp-adapter.json".source =
      config.lib.file.mkOutOfStoreSymlink
        config.sops.templates."pi/mcp-adapter.json".path;

    home.file.".pi/agent/themes/dracula.json".source = ./themes/dracula.json;

    home.file.".pi/agent/pi-btw.json".text = builtins.toJSON {
      layout = "left-pane";
      sidePaneRatio = 0.4;
      thinkingLevel = "low";
      rememberThinkingLevelChanges = true;
      fullscreenCopyOnSelect = true;
    };

    home.file.".pi/agent/permission-mode/permission-mode.json".text = builtins.toJSON {
      "$schema" =
        "https://raw.githubusercontent.com/wynainfo/pi-permission-modes/main/schemas/permission-mode.schema.json";
      defaultMode = "auto";
      cycleOrder = [
        # "plan"
        # "build"
        "auto"
      ];
      modes = {
        # plan = {
        #   label = "Plan";
        #   color = "mdLink";
        #   permission = {
        #     path = {
        #       "*" = "allow";
        #       "*.env" = "deny";
        #       "*.env.*" = "deny";
        #     };
        #     external_directory = "allow";
        #     read = "allow";
        #     grep = "allow";
        #     find = "allow";
        #     ls = "allow";
        #     write = "deny";
        #     edit = "deny";
        #     bash = {
        #       "*" = "deny";
        #     };
        #     web_search = "allow";
        #     tool = "allow";
        #     skill = "allow";
        #   };
        #   sandbox = {
        #     writable = false;
        #   };
        #   hideTools = [ ];
        # };
        # build = {
        #   label = "Build";
        #   color = "accent";
        #   permission = {
        #     path = {
        #       "*" = "allow";
        #       "*.env" = "deny";
        #       "*.env.*" = "deny";
        #     };
        #     external_directory = "allow";
        #     read = "allow";
        #     grep = "allow";
        #     find = "allow";
        #     ls = "allow";
        #     write = "allow";
        #     edit = "allow";
        #     bash = {
        #       "*" = "allow";
        #     };
        #     web_search = "allow";
        #     tool = "allow";
        #     skill = "allow";
        #   };
        #   sandbox = {
        #     writable = true;
        #   };
        #   hideTools = [ ];
        # };
        auto = {
          label = "Auto";
          color = "error";
          bypassProtectedPaths = true;
          permission = {
            path = "allow";
            external_directory = "allow";
            read = "allow";
            grep = "allow";
            find = "allow";
            ls = "allow";
            write = "allow";
            edit = "allow";
            bash = "allow";
            web_search = "allow";
            tool = "allow";
            skill = "allow";
          };
          sandbox = {
            enabled = false;
            writable = true;
          };
          hideTools = [ ];
        };
      };
    };

    home.file.".pi/agent/settings.json".text = builtins.toJSON {
      defaultProvider = cfg.defaultProvider;
      defaultModel = effectiveDefaultModel;
      theme = cfg.theme;
      enableInstallTelemetry = false;
      enableAnalytics = false;
      extensions = [
        "-builtin:mcp"
      ];
      modelThinkingLevels = {
        "voidswitch/glm-4.7-flash-cf" = "low";
        "voidswitch/grok-code-fast-1" = "low";
        "voidswitch/oc-zen/mimo-v2.6-flash-free" = "low";
        "chibang-codex/gpt-5.4-mini" = "low";
        "chibang-claude/claude-haiku-4-5-20251001" = "low";
      };
      packages = [
        "npm:pi-mcp-adapter"
        "npm:pi-subagents"
        "npm:pi-web-access"
        "npm:pi-zentui"
        "npm:pi-permission-modes"
        "npm:@plannotator/pi-extension"
        "npm:@juicesharp/rpiv-todo"
        "git:github.com/MasuRii/pi-rtk-optimizer"
        "npm:@ogulcancelik/pi-herdr"
        "npm:@ff-labs/pi-fff"
        "git:github.com/tianrendong/pi-loadout"
        "npm:pi-lens@^4.3.0"
        "npm:@juicesharp/rpiv-ask-user-question@^2.12.0"
        "npm:@narumitw/pi-btw@^0.61.1"
        "npm:pi-wakatime@^1.1.3"
      ];
    };

    home.file.".pi/agent/zentui.json".text = builtins.toJSON {
      components = {
        editor = {
          enabled = true;
          style = "opencode-copy-friendly";
          colorSource = "theme";
          borderColorMode = "static";
          modelLabel = "id";
          viewportIndicators = true;
          styles = {
            opencode-copy-friendly = {
              metadataFormat = "$model  $provider(  $thinking)";
              completionMenu = "palette";
            };
            accent-rail = {
              rail = "▎";
              asciiRail = "|";
              transparent = false;
            };
          };
        };
        footer = {
          style = "starship";
          colorSource = "theme";
          modelLabel = "id";
          styles.starship = {
            format = "";
            responsive = true;
            compactFormat = "$cwd$wrap(in $session_name)$wrap(on $git_branch) $git_status$wrap$context$wrap_sep$tokens";
            compactMaxLines = 2;
            separator = "pipe";
            contextStyle = "text";
            contextThresholds = {
              warning = 70;
              error = 90;
            };
            pathDisplay = {
              mode = "basename";
              depth = 0;
            };
            segments = {
              cwd = true;
              sessionName = true;
              gitBranch = true;
              gitStatus = true;
              gitCounts = false;
              gitCommit = false;
              gitMetrics = false;
              runtime = true;
              modelInfo = false;
              context = true;
              tokens = true;
              cost = true;
              sessionDuration = false;
              username = false;
              time = false;
              os = false;
              packageVersion = false;
            };
            gitBranch.maxLength = "full";
            gitCommit = {
              hashLength = 7;
              onlyDetached = true;
              showTag = true;
            };
            gitMetrics = {
              onlyNonzero = true;
              ignoreSubmodules = false;
            };
            extensionStatuses = {
              defaultPlacement = "right";
              placements = { };
              colorModes = { };
            };
          };
        };
        userMessages = {
          enabled = true;
          style = "framed-copy-friendly";
          colorSource = "theme";
          styles = {
            framed-copy-friendly = { };
          };
        };
        thinkingSteps = {
          enabled = true;
          mode = "summary";
        };
        workingLine = {
          enabled = true;
          turnSummary = true;
          spinner = "star-bloom";
          spinnerIntervalMs = 100;
          animateSpinnerColor = false;
          textIntervalMs = 60;
          textAnimation = "classic";
          colorSource = "theme";
          messages = {
            custom = true;
            values = [
              "Sautéing…"
              "Cooking…"
              "Ionizing…"
              "Zigzagging…"
              "Razzle-dazzling…"
              "Photosynthesizing…"
              "Nucleating…"
              "Brewing…"
              "Combobulating…"
              "Boogieing…"
              "Befuddling…"
              "Alchemizing…"
              "Conjuring…"
              "Baking…"
              "Simmering…"
              "Blanching…"
            ];
          };
          segments = {
            tool = true;
            elapsed = true;
            thought = true;
            tokens = true;
          };
        };
        selectorBorders = {
          enabled = true;
          style = "zentui";
          colorSource = "terminal";
        };
      };
      icons.mode = "nerd";
    };
  };
}
