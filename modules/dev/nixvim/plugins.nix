{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
let
  cfg = config.rhen.nixvim;
in
mkIf cfg.enable {
  programs.nixvim = {
    colorscheme = "dracula";

    colorschemes.dracula-nvim.enable = true;

    # 字节码编译配置与插件，启动提速
    performance.byteCompileLua = {
      enable = true;
      nvimRuntime = true;
      plugins = true;
    };

    # ── 补全：blink.cmp（取代 nvim-cmp，luasnip 仍为 snippet 引擎）──────
    plugins.luasnip = {
      enable = true;
      fromVscode = [ { } ]; # friendly-snippets
    };

    plugins.friendly-snippets.enable = true;

    plugins.blink-cmp = {
      enable = true;
      settings = {
        # enter 确认 + Tab 走 snippet/选下一个
        keymap = {
          preset = "enter";
          "<Tab>" = [
            "snippet_forward"
            "select_next"
            "fallback"
          ];
          "<S-Tab>" = [
            "snippet_backward"
            "select_prev"
            "fallback"
          ];
        };
        completion = {
          documentation = {
            auto_show = true;
            auto_show_delay_ms = 200;
          };
          ghost_text.enabled = true;
          accept.auto_brackets.enabled = true;
        };
        appearance.nerd_font_variant = "normal";
        # 内置签名帮助，取代 lsp_signature.nvim
        signature.enabled = true;
        sources.default = [
          "lsp"
          "snippets"
          "path"
          "buffer"
        ];
      };
    };

    # ── 搜索与导航 ────────────────────────────────────────
    plugins.telescope = {
      enable = true;
      extensions.fzf-native.enable = true;
      keymaps = {
        "<leader>ff" = "find_files";
        "<leader>fg" = "live_grep";
        "<leader>fb" = "buffers";
        "<leader>fh" = "help_tags";
        "<leader>fd" = "diagnostics";
      };
      settings.defaults.file_ignore_patterns = [
        "node_modules"
        ".git/"
        "target/"
        "result/"
        "__pycache__"
      ];
    };

    # 选中词高亮由 snacks.words 提供（illuminate 已移除）

    # 面包屑 winbar（IDE 风格文件路径 + 符号层级）
    plugins.dropbar.enable = true;

    # harpoon：核心文件快速跳转
    plugins.harpoon = {
      enable = true;
      settings.save_on_toggle = true;
    };

    # yanky：粘贴历史环
    plugins.yanky.enable = true;

    # ── 状态栏与 UI ───────────────────────────────────────
    plugins.lualine = {
      enable = true;
      settings = {
        options = {
          theme = "dracula";
          component_separators = {
            left = "│";
            right = "│";
          };
          section_separators = {
            left = "";
            right = "";
          };
        };
      };
    };

    plugins.gitsigns = {
      enable = true;
      settings = {
        current_line_blame = true;
        current_line_blame_opts = {
          delay = 500;
          virtual_text_pos = "eol";
        };
      };
    };

    # ── snacks.nvim 全家桶 ───────────────────────────────
    # 统一替换：toggleterm（终端）、lazygit.nvim、dressing、
    # illuminate、indent-blankline、nvim-notify 六个独立插件
    plugins.snacks = {
      enable = true;
      settings = {
        # 大文件检测：>1.5MB 自动禁用重型功能
        bigfile.enabled = true;
        # 通知系统：接管 vim.notify（fidget 只做 LSP 进度，不再 override）
        notifier = {
          enabled = true;
          timeout = 3000;
        };
        # 快速文件渲染（在插件加载前先显示内容）
        quickfile.enabled = true;
        # 状态列：git/diagnostic/fold 标记一体化
        statuscolumn.enabled = true;
        # 选中词高亮（替代 illuminate），]]/[[ 跳转引用在 keymaps 里
        words.enabled = true;
        # 缩进线 + scope 动画（替代 indent-blankline）
        indent.enabled = true;
        # vim.ui.input 美化（替代 dressing.input；select 走 telescope-ui-select）
        input.enabled = true;
        # scratch 临时缓冲区
        scratch.enabled = true;
        # zen 专注模式 / zoom 窗口放大
        zen.enabled = true;
        # 终端 / lazygit 是纯 API 模块无需 enabled，键位在 keymaps.nix
        # dashboard 启动页
        dashboard = {
          enabled = true;
          preset = {
            # 用 telescope 作为文件/搜索后端
            pick = "telescope.nvim";
            keys = [
              {
                icon = " ";
                key = "f";
                desc = "查找文件";
                action = ":Telescope find_files";
              }
              {
                icon = " ";
                key = "n";
                desc = "新建文件";
                action = ":ene | startinsert";
              }
              {
                icon = " ";
                key = "g";
                desc = "全文搜索";
                action = ":Telescope live_grep";
              }
              {
                icon = " ";
                key = "r";
                desc = "最近文件";
                action = ":Telescope oldfiles";
              }
              {
                icon = " ";
                key = "p";
                desc = "项目列表";
                action = ":Telescope projects";
              }
              {
                icon = " ";
                key = "s";
                desc = "恢复会话";
                action = ":lua require('persistence').load()";
              }
              {
                icon = " ";
                key = "q";
                desc = "退出";
                action = ":qa";
              }
            ];
          };
          sections = [
            { section = "header"; }
            {
              section = "keys";
              gap = 1;
              padding = 1;
            }
            {
              pane = 2;
              icon = " ";
              title = "最近文件";
              section = "recent_files";
              indent = 2;
              padding = 1;
            }
            {
              pane = 2;
              icon = " ";
              title = "项目";
              section = "projects";
              indent = 2;
              padding = 1;
            }
          ];
        };
      };
    };

    plugins.which-key = {
      enable = true;
      settings = {
        delay = 0;
        spec = [
          {
            __unkeyed-1 = "<leader>f";
            group = "查找 / Telescope";
          }
          {
            __unkeyed-1 = "<leader>c";
            group = "代码 / Code";
          }
          {
            __unkeyed-1 = "<leader>g";
            group = "Git";
          }
          {
            __unkeyed-1 = "<leader>W";
            group = "窗口 / Window";
          }
          {
            __unkeyed-1 = "<leader>x";
            group = "诊断 / Trouble";
          }
          {
            __unkeyed-1 = "<leader>t";
            group = "终端 / Terminal";
          }
          {
            __unkeyed-1 = "<leader>b";
            group = "Buffer";
          }
          {
            __unkeyed-1 = "<leader>d";
            group = "调试 / Debug";
          }
          {
            __unkeyed-1 = "<leader>h";
            group = "Harpoon";
          }
          {
            __unkeyed-1 = "<leader>s";
            group = "搜索替换 / GrugFar";
          }
          {
            __unkeyed-1 = "<localleader>";
            group = "+本地 leader（语言）";
          }
        ];
      };
    };

    # 终端已由 snacks.terminal 接管（toggleterm 已移除）
    plugins.trouble = {
      enable = true;
    };

    plugins.flash = {
      enable = true;
      settings = {
        labels = "asdfghjklqwertyuiopzxcvbnm";
        modes = {
          search.enabled = true;
          char.enabled = true;
        };
      };
    };

    plugins.mini = {
      enable = true;
      modules = {
        surround = { };
        pick = { };
        tabline = { };
      };
    };

    # fidget 只负责 LSP 进度展示；vim.notify 由 snacks.notifier 接管
    plugins.fidget = {
      enable = true;
      settings = {
        notification.override_vim_notify = false;
      };
    };

    plugins.nvim-autopairs.enable = true;

    plugins.render-markdown.enable = true;

    plugins.comment.enable = true;

    plugins.todo-comments = {
      enable = true;
      settings.signs = true;
    };

    # 缩进线已由 snacks.indent 提供（indent-blankline 已移除）

    plugins.colorizer.enable = true;

    # neo-tree 常驻文件树（VSCode 风格侧边栏，替代 Oil）
    plugins.neo-tree = {
      enable = true;
      settings = {
        close_if_last_window = true;
        filesystem = {
          # 接管 netrw，nvim <dir> 直接开树
          hijack_netrw_behavior = "open_default";
          follow_current_file = {
            enabled = true;
            leave_dirs_open = true;
          };
          use_libuv_file_watcher = true;
          filtered_items.visible = false;
        };
        window = {
          width = 32;
          position = "left";
        };
      };
    };

    # vim.ui.select 美化为 telescope 弹窗（配合 snacks.input 替代 dressing）
    plugins.telescope.extensions.ui-select.enable = true;

    plugins.neogen = {
      enable = true;
      keymaps.generate = "<leader>cg";
    };

    plugins.dial.enable = true;

    plugins.lint = {
      enable = true;
      # 保存时触发（autoCmd 默认 BufWritePost → try_lint）
      linters = {
        ruff.cmd = lib.getExe pkgs.ruff;
        eslint.cmd = lib.getExe pkgs.eslint_d;
      };
      # 整体覆写：nixvim 默认表含未安装的 vale/jsonlint 等
      lintersByFt = {
        python = [ "ruff" ];
        javascript = [ "eslint" ];
        typescript = [ "eslint" ];
      };
    };

    # ── 会话项目化（替代 auto-session）─────────────────────
    # project.nvim 记录项目历史 + 切换项目时自动 cd 到根目录
    plugins.project-nvim = {
      enable = true;
      enableTelescope = true;
      settings = {
        manual_mode = false;
        detection_methods = [
          "lsp"
          "pattern"
        ];
        patterns = [
          ".git"
          "flake.nix"
          "package.json"
          "Cargo.toml"
          "pyproject.toml"
          "go.mod"
        ];
        silent_chdir = true;
      };
    };

    # persistence.nvim：按目录+git 分支保存会话
    plugins.persistence = {
      enable = true;
      settings = {
        branch = true;
        need = 1;
      };
    };

    # ── IDE 化：Git / 折叠 / 搜索替换 / 重命名 ──────────────
    # lazygit.nvim 已移除，由 snacks.lazygit 接管（含配色与 nvim-remote 编辑集成）

    # nvim-ufo：LSP/treesitter 折叠（IDE 风格，带折叠预览）
    plugins.nvim-ufo = {
      enable = true;
      settings = {
        provider_selector.__raw = ''
          function(bufnr, filetype, buftype)
            return { "lsp", "indent" }
          end
        '';
      };
    };

    # 项目级搜索替换
    plugins.grug-far.enable = true;

    # LSP 重命名实时预览（依赖 inccommand=split，已在 core 开启）
    plugins.inc-rename.enable = true;

    # ── 调试（DAP）────────────────────────────────────────
    plugins.dap = {
      enable = true;
      adapters = {
        executables.codelldb = {
          command = lib.getExe' pkgs.lldb "lldb-dap";
        };
      };
      configurations = {
        rust = [
          {
            type = "codelldb";
            request = "launch";
            name = "Launch executable";
            program.__raw = ''
              function()
                return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", "file")
              end
            '';
            cwd = "\${workspaceFolder}";
            stopOnEntry = false;
          }
        ];
        c = [
          {
            type = "codelldb";
            request = "launch";
            name = "Launch executable";
            program.__raw = ''
              function()
                return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
              end
            '';
            cwd = "\${workspaceFolder}";
            stopOnEntry = false;
          }
        ];
      };
    };

    plugins.dap-ui.enable = true;
    plugins.dap-virtual-text.enable = true;
    # python 调试（debugpy 由 nixvim 自动包进 python3 环境）
    plugins.dap-python.enable = true;
    # go 调试（delve 走 PATH，go 模块已提供工具链则可用）
    plugins.dap-go.enable = true;
  };
}
