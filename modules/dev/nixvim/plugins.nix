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
    # telescope 已全面移除，由 snacks.picker 接管（键位见 keymaps.nix）

    # 选中词高亮由 snacks.words 提供（illuminate 已移除）

    # 面包屑 winbar（IDE 风格文件路径 + 符号层级）
    plugins.dropbar.enable = true;

    # harpoon：核心文件快速跳转
    # 注意 harpoon2 的配置层级：save_on_toggle 必须在 settings 子表内，
    # 顶层放裸布尔会导致 merge_config 的 tbl_extend 崩溃
    plugins.harpoon = {
      enable = true;
      settings.settings = {
        save_on_toggle = true;
        sync_on_ui_close = true;
      };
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
        # vim.ui.input 美化；vim.ui.select 由 picker.ui_select 接管
        input.enabled = true;
        # scratch 临时缓冲区
        scratch.enabled = true;
        # zen 专注模式 / zoom 窗口放大
        zen.enabled = true;
        # 平滑滚动：默认关闭，这里显式开启（<leader>uS 可随时切换）
        # 终端只能按整行插值（不像 Neovide 能做像素级），所以策略是
        # 「帧多、总时长短」：120ms 内走完约 40 帧，接近 Neovide 的
        # scroll_animation_length=0.15；拖长反而显得卡。
        # 长按翻页走更快的 repeat 参数，否则 30 行会拖成慢动作。
        # Neovide 下由 neovide.nix 关掉（它自己就是像素级平滑滚动）。
        scroll = {
          enabled = true;
          animate = {
            duration = {
              step = 3;
              total = 120;
            };
            easing = "outCubic";
          };
          animate_repeat = {
            delay = 80;
            duration = {
              step = 3;
              total = 60;
            };
            easing = "linear";
          };
        };
        # ── picker：全面替代 telescope ──
        # ui_select=true 时 vim.ui.select 自动走 picker（yanky/代码操作等受益），
        # 因此不再需要 telescope-ui-select
        picker = {
          enabled = true;
          ui_select = true;
        };
        # terminal：默认底部水平分割（VSCode Ctrl+` 风格），高度 35%。
        # 保留 snacks 默认的 double-Esc（终端程序仍能收到单个 Esc）；
        # 全局 <Esc> t 映射对普通终端依然生效
        terminal = {
          win = {
            position = "bottom";
            height = 0.35;
          };
        };
        # 文件浏览器：picker 化的树，替代 neo-tree（<leader>e / <leader>fE）
        # 默认 sidebar 布局、follow_file，自带 git status / 诊断标记
        explorer = {
          enabled = true;
          replace_netrw = true;
        };
        # dashboard 启动页
        dashboard = {
          enabled = true;
          preset = {
            keys = [
              {
                icon = " ";
                key = "f";
                desc = "查找文件";
                action = ":lua Snacks.dashboard.pick('files')";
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
                action = ":lua Snacks.dashboard.pick('live_grep')";
              }
              {
                icon = " ";
                key = "r";
                desc = "最近文件";
                action = ":lua Snacks.dashboard.pick('oldfiles')";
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
            group = "查找 / Picker";
          }
          {
            __unkeyed-1 = "<leader>q";
            group = "会话 / Session";
          }
          {
            __unkeyed-1 = "<leader>m";
            group = "Markdown";
          }
          {
            __unkeyed-1 = "<leader>u";
            group = "界面开关 / UI";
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
            __unkeyed-1 = "<leader>z";
            group = "专注 / Zen";
          }
          {
            __unkeyed-1 = "<leader>i";
            group = "Inlay hints";
          }
          {
            __unkeyed-1 = "gs";
            group = "包围 / Surround";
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
        # 改用 gs 前缀：默认 sa/sd/sr 与 flash 的 s 冲突
        # （按 s 要等 timeoutlen，flash 搜索输入 a/d/r 会误触 surround）
        surround = {
          mappings = {
            add = "gsa";
            delete = "gsd";
            find = "gsf";
            find_left = "gsF";
            highlight = "gsh";
            replace = "gsr";
            update_n_lines = "gsn";
          };
        };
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

    # Markdown 编辑器内渲染（conceal 型预览：看到的即排版，光标行仍是源码）
    plugins.render-markdown = {
      enable = true;
      settings = {
        debounce = 100;
        heading = {
          sign = false;
          width = "full";
          position = "inline";
          border = true;
          border_virtual = true;
          icons = [
            "󰲡 "
            "󰲣 "
            "󰲥 "
            "󰲧 "
            "󰲩 "
            "󰲫 "
          ];
        };
        bullet = {
          icons = [
            "● "
            "○ "
            "◆ "
          ];
          right_pad = 1;
        };
        checkbox = {
          right_pad = 1;
          unchecked.icon = "󰄱 ";
          checked.icon = "󰱒 ";
        };
        code = {
          sign = false;
          width = "full";
          right_pad = 1;
          border = "thin";
          language_pad = 1;
        };
        dash = {
          width = "full";
          icon = "─";
        };
        pipe_table = {
          preset = "round";
          cell = "padded";
          padding = 1;
        };
        quote.icon = "▋";
        sign.enabled = false;
      };
    };

    # Markdown 浏览器预览：看真实排版（宽表格 / Mermaid / 图片 / 打印）
    # 与上面的编辑器内渲染是互补关系：编辑用 render-markdown，验收用浏览器。
    plugins.markdown-preview = {
      enable = true;
      settings = {
        auto_start = 0;
        auto_close = 1;
        echo_preview_url = 1;
        theme = "dark";
        page_title = "$file";
        preview_options = {
          hide_yaml_meta = 1;
          disable_filename = 1;
        };
        markdown_css = "${config.home.homeDirectory}/.config/markdown-preview/dracula.css";
      };
    };

    plugins.comment.enable = true;

    plugins.todo-comments = {
      enable = true;
      settings.signs = true;
    };

    # 缩进线已由 snacks.indent 提供（indent-blankline 已移除）

    plugins.colorizer.enable = true;

    # 嵌套括号着色：Nix / TS / Rust 的深层括号在单色下难扫，
    # treesitter 驱动，与现有高亮体系同源（大文件由 snacks.bigfile 保护）
    plugins.rainbow-delimiters = {
      enable = true;
      settings.strategy.default = "global";
    };

    # 文件树已由 snacks.explorer 提供（neo-tree 已移除，
    # 连带去掉 edgy 左栏与 close_if_last_window / follow_current_file 等 workaround）

    # ── edgy.nvim：固定边框布局 ─────────────────────────
    # 右大纲（trouble symbols）+ dap-ui scopes、
    # 下 trouble 诊断 + qf + dap console。
    # 文件浏览器改由 snacks.explorer 提供（模态侧栏，无需固定边框）；
    # 终端回到普通底部分割，不再钉进 edgy。
    plugins.edgy = {
      enable = true;
      settings = {
        right = [
          {
            title = "符号大纲";
            ft = "trouble";
            pinned = true;
            collapsed = true;
            open = "Trouble symbols toggle focus=false win.position=right";
            filter.__raw = ''
              function(buf, win)
                return vim.w[win].trouble
                  and vim.w[win].trouble.mode == "symbols"
              end
            '';
          }
          {
            title = "调试变量";
            ft = "dapui_scopes";
            pinned = false;
          }
          {
            title = "调试栈帧/断点";
            ft = "dapui_stacks";
            pinned = false;
          }
          {
            ft = "dapui_breakpoints";
            pinned = false;
          }
          {
            ft = "dapui_watches";
            pinned = false;
          }
        ];
        bottom = [
          {
            title = "诊断";
            ft = "trouble";
            filter.__raw = ''
              function(buf, win)
                return vim.w[win].trouble
                  and vim.w[win].trouble.mode ~= "symbols"
              end
            '';
          }
          {
            ft = "qf";
            title = "QuickFix";
          }
          {
            ft = "dap-repl";
            title = "调试控制台";
          }
          {
            ft = "dapui_console";
            pinned = false;
          }
          {
            ft = "help";
            size.height = 20;
            filter.__raw = ''
              function(buf)
                return vim.bo[buf].buftype == "help"
              end
            '';
          }
        ];
        animate.enabled = false;
        options = {
          right.size = 34;
          bottom.size = 10;
        };
      };
    };

    # vim.ui.select 已由 snacks.picker 的 ui_select 接管（telescope 已移除）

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
    # project.nvim 已移除：snacks.picker.projects 原生扫描项目
    # （recent 文件 git 根 + dev 目录 fd 扫描），选择后自动 cd + 恢复会话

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
    # ufo 要求 foldlevel 足够大，否则文件一打开就全部折叠
    opts = {
      foldlevel = 99;
      foldlevelstart = 99;
      foldenable = true;
    };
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
    # 调试会话开始时自动打开 dap-ui，结束/退出时自动关闭
    extraConfigLua = ''
      do
        local ok_dap, dap = pcall(require, "dap")
        local ok_ui, dapui = pcall(require, "dapui")
        if ok_dap and ok_ui then
          dap.listeners.after.event_initialized["dapui_auto"] = function() dapui.open() end
          dap.listeners.before.event_terminated["dapui_auto"] = function() dapui.close() end
          dap.listeners.before.event_exited["dapui_auto"] = function() dapui.close() end
        end
      end
    '';
    plugins.dap-virtual-text.enable = true;
    # python 调试（debugpy 由 nixvim 自动包进 python3 环境）
    plugins.dap-python.enable = true;
    # go 调试（delve 走 PATH，go 模块已提供工具链则可用）
    plugins.dap-go.enable = true;
  };
}
