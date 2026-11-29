{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
mkIf config.rhen.nixvim.enable {
  programs.nixvim = {
    # 诊断呈现：lsp-lines 接管 virtual_lines（仅当前行显示，其余行看行首 sign）。
    # virtual_text=false 已由 lsp-lines 模块自动设置，避免行内/行尾双重显示。
    diagnostic.settings = {
      virtual_lines = {
        only_current_line = true;
      };
      severity_sort = true;
      float.border = "rounded";
    };

    plugins.treesitter = {
      enable = true;
      settings.highlight.enable = true;
      settings.indent.enable = true;
    };
    # 上下文头：限制行数，避免长函数吃掉半屏（<leader>uC 可随时开关）
    plugins.treesitter-context = {
      enable = true;
      settings = {
        max_lines = 3;
        multiline_threshold = 20;
      };
    };

    plugins.lsp = {
      enable = true;
      servers = {
        lua_ls = {
          enable = true;
          package = pkgs.lua-language-server;
          settings.Lua = {
            diagnostics.globals = [ "vim" ];
            workspace.checkThirdParty = false;
            telemetry.enable = false;
          };
        };
        nixd = {
          enable = true;
          package = pkgs.nixd;
          settings.formatting.command = [ (lib.getExe pkgs.nixfmt) ];
        };
        bashls = {
          enable = true;
          package = pkgs.bash-language-server;
        };
        pyright = {
          enable = true;
          package = pkgs.pyright;
          # lint/格式由 ruff + conform 负责，pyright 只做补全与跳转
          settings.python.analysis = {
            typeCheckingMode = "off";
            diagnosticMode = "openFilesOnly";
          };
        };
        ts_ls = {
          enable = true;
          package = pkgs.typescript-language-server;
        };
        rust_analyzer = {
          enable = true;
          package = pkgs.rust-analyzer;
          # rustup 管理工具链，cargo/rustc/rustfmt 已在 PATH，无需 nixvim 代装
          installCargo = false;
          installRustc = false;
          installRustfmt = false;
          settings."rust-analyzer".check.command = "clippy";
        };
        clangd = {
          enable = true;
          package = pkgs.clang-tools;
        };
        gopls = {
          enable = true;
          package = pkgs.gopls;
          settings.gopls = {
            staticcheck = true;
            completeUnimported = true;
          };
        };
        jdtls = {
          enable = true;
          package = pkgs.jdt-language-server;
        };
      };
      keymaps.lspBuf = {
        gd = "definition";
        gD = "references";
        gt = "type_definition";
        gi = "implementation";
        K = "hover";
        "<leader>rn" = "rename";
        "<leader>ca" = "code_action";
      };
      keymaps.diagnostic = {
        "]d" = "goto_next";
        "[d" = "goto_prev";
      };
    };

    plugins.lsp-lines.enable = true;

    # 签名帮助由 blink.cmp 内置 signature 提供，不再使用 lsp_signature.nvim

    plugins.conform-nvim = {
      enable = true;
      settings = {
        # 显式绑定 store 路径，不依赖 PATH（rustfmt/gofmt 走 rustup/go 工具链除外）
        formatters = {
          nixfmt.command = lib.getExe pkgs.nixfmt;
          stylua.command = lib.getExe pkgs.stylua;
          black.command = lib.getExe pkgs.black;
          isort.command = lib.getExe pkgs.isort;
          prettierd.command = lib.getExe pkgs.prettierd;
        };
        formatters_by_ft = {
          nix = [ "nixfmt" ];
          lua = [ "stylua" ];
          python = [
            "isort"
            "black"
          ];
          rust = [ "rustfmt" ];
          go = [ "gofmt" ];
          javascript = [ "prettierd" ];
          typescript = [ "prettierd" ];
          json = [ "prettierd" ];
          yaml = [ "prettierd" ];
          markdown = [ "prettierd" ];
          html = [ "prettierd" ];
          css = [ "prettierd" ];
          "*" = [ "trim_whitespace" ];
        };
        format_on_save = {
          # 新版 conform 用 lsp_format（fallback 表示 LSP 格式化仅作兜底）
          lsp_format = "fallback";
          timeout_ms = 1000;
        };
      };
    };

    # ── inlay hints 与 codelens ──────────────────────────
    # inlay hints：支持 inlayHint 的 server attach 后默认开启，
    # <leader>ih 全局开关。rust_analyzer/gopls/ts_ls/lua_ls/clangd 均支持。
    # codelens：支持 codeLens 的 server attach 后自动刷新，
    # <leader>cl 运行 / <leader>cL 刷新。
    autoGroups.LspInlayCodelens.clear = true;
    autoCmd = [
      {
        event = [ "LspAttach" ];
        group = "LspInlayCodelens";
        callback.__raw = ''
          function(args)
            local client = vim.lsp.get_client_by_id(args.data.client_id)
            if not client then
              return
            end
            -- inlay hints：默认启用（vim.lsp.inlay_hint 在 0.11+ 为全局状态）
            if client:supports_method("textDocument/inlayHint") then
              vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
            end
            -- codelens：attach 即刷新，之后由下面的 autocmd 周期刷新
            if client:supports_method("textDocument/codeLens") then
              vim.lsp.codelens.refresh({ bufnr = args.buf })
            end
          end
        '';
      }
      {
        event = [
          "BufEnter"
          "CursorHold"
          "InsertLeave"
        ];
        group = "LspInlayCodelens";
        callback.__raw = ''
          function(args)
            -- 只有当前 buffer 存在支持 codelens 的 client 才刷新
            for _, client in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
              if client:supports_method("textDocument/codeLens") then
                vim.lsp.codelens.refresh({ bufnr = args.buf })
                return
              end
            end
          end
        '';
      }
    ];

    # ts_ls 与 lua_ls 的 inlay hints 默认关闭，这里显式启用
    plugins.lsp.servers.ts_ls.settings.typescript.inlayHints = {
      includeInlayParameterNameHints = "all";
      includeInlayFunctionParameterTypeHints = true;
      includeInlayVariableTypeHints = true;
      includeInlayEnumMemberValueHints = true;
    };
    plugins.lsp.servers.ts_ls.settings.javascript.inlayHints = {
      includeInlayParameterNameHints = "all";
      includeInlayFunctionParameterTypeHints = true;
      includeInlayVariableTypeHints = true;
    };
    plugins.lsp.servers.lua_ls.settings.Lua.hint = {
      enable = true;
      paramType = true;
      paramName = "All";
    };
    # gopls 的 inlay hints（gopls 用 hints 命名空间）
    plugins.lsp.servers.gopls.settings.gopls.hints = {
      parameterNames = true;
      assignVariableTypes = true;
      constantValues = true;
      compositeLiteralTypes = true;
    };

    keymaps = [
      {
        mode = "n";
        key = "<leader>ih";
        action.__raw = "function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 }) end";
        options.desc = "开关 inlay hints";
      }
      {
        mode = "n";
        key = "<leader>cl";
        action.__raw = "function() vim.lsp.codelens.run() end";
        options.desc = "运行 codelens 操作";
      }
      {
        mode = "n";
        key = "<leader>cL";
        action.__raw = "function() vim.lsp.codelens.refresh({ bufnr = 0 }) end";
        options.desc = "刷新 codelens";
      }
    ];

    extraConfigLua = ''
      vim.lsp.config('typos_lsp', {
        cmd = { "${lib.getExe pkgs.typos-lsp}" },
        filetypes = { "python", "rust", "nix", "go", "javascript", "typescript", "lua", "yaml", "json", "markdown", "bash", "html", "css" },
        root_dir = function(bufnr)
          return vim.fs.root(bufnr, { ".git", "pyproject.toml", "Cargo.toml", "flake.nix", "go.mod", "package.json" })
        end,
        settings = {
          typos_lsp = {
            diagnosticSeverity = "Hint",
          },
        },
      })
      vim.lsp.enable('typos_lsp')
    '';
  };

  home.packages = with pkgs; [
    stylua
    black
    isort
    prettierd
    typos-lsp
    # snacks.picker 的外部依赖：文件/项目扫描（fd）与全文搜索（rg）
    fd
    ripgrep
  ];
}
