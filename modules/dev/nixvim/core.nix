{
  lib,
  pkgs,
  config,
  ...
}:
with lib;
let
  cfg = config.rhen.nixvim;
in
{
  config = mkIf cfg.enable {
    programs.nixvim = {
      viAlias = true;
      vimAlias = true;

      globals = {
        mapleader = " ";
        maplocalleader = "\\";
      };

      opts = {
        number = true;
        relativenumber = true;
        shiftwidth = 2;
        tabstop = 2;
        expandtab = true;
        smartindent = true;
        ignorecase = true;
        smartcase = true;
        signcolumn = "yes";
        cursorline = true;
        scrolloff = 8;
        sidescrolloff = 8;
        swapfile = false;
        backup = false;
        undofile = true;
        # agent 在另一个 pane 修改文件后，切回 nvim 自动重载
        autoread = true;
        splitbelow = true;
        splitright = true;
        completeopt = "menu,menuone,noselect";
        updatetime = 300;
        mouse = "a";
        wrap = false;
        termguicolors = true;
        clipboard = lib.mkForce "unnamedplus";
        # 未保存退出时弹确认而不是报错
        confirm = true;
        # :s 替换实时预览
        inccommand = "split";
        # 全局状态栏，分屏时更干净
        laststatus = 3;
        # 分屏时滚动位置不跳
        splitkeep = "screen";
        # 补全菜单限高
        pumheight = 15;
        # 显示不可见字符（tab/尾随空格），缩进错误一眼可见
        list = true;
        listchars = {
          tab = "→ ";
          trail = "·";
          nbsp = "␣";
        };
      };

      clipboard.providers.wl-copy.enable = true;

      # Neovim 0.12 起 nvim_create_autocmd 不再接受字符串形式的 group 名，
      # 必须先由 nvim_create_augroup 显式创建，否则启动报错 Invalid 'group'。
      autoGroups = {
        YankHighlight.clear = true;
        RestoreCursor.clear = true;
        AutoMkdir.clear = true;
        CloseWithQ.clear = true;
        TermOpts.clear = true;
      };

      autoCmd = [
        {
          event = [ "TermOpen" ];
          pattern = [ "*" ];
          command = "startinsert";
        }
        # 终端进程退出后的 buffer 清理由 snacks.terminal 的 auto_close 处理，
        # 不再需要 toggleterm 时代的手动 TermClose autocmd
        {
          event = [ "TextYankPost" ];
          pattern = [ "*" ];
          group = "YankHighlight";
          callback = {
            # 0.11+ 推荐使用 vim.hl.on_yank
            __raw = "function() vim.hl.on_yank({ higroup = 'IncSearch', timeout = 150 }) end";
          };
        }
        {
          event = [ "VimResized" ];
          pattern = [ "*" ];
          command = "tabdo wincmd =";
        }
        {
          # 打开文件时恢复上次光标位置（不超过文件末尾，且不用于 git 提交信息等）
          event = [ "BufReadPost" ];
          pattern = [ "*" ];
          group = "RestoreCursor";
          callback = {
            __raw = ''
              function(ev)
                if vim.bo[ev.buf].filetype == "gitcommit" or vim.bo[ev.buf].filetype == "gitrebase" then
                  return
                end
                local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
                local line_count = vim.api.nvim_buf_line_count(ev.buf)
                if mark[1] > 0 and mark[1] <= line_count then
                  pcall(vim.api.nvim_win_set_cursor, 0, mark)
                end
              end
            '';
          };
        }
        {
          # 写入路径中不存在的目录时自动创建
          event = [ "BufWritePre" ];
          pattern = [ "*" ];
          group = "AutoMkdir";
          callback = {
            __raw = ''
              function(ev)
                if ev.match:match("^%w%w+://") then
                  return
                end
                local dir = vim.fn.fnamemodify(ev.match, ":p:h")
                if vim.fn.isdirectory(dir) == 0 then
                  vim.fn.mkdir(dir, "p")
                end
              end
            '';
          };
        }
        {
          # q 关闭 qf/help/man/checkhealth 等特殊窗口
          event = [ "FileType" ];
          pattern = [
            "qf"
            "help"
            "man"
            "checkhealth"
            "lspinfo"
            "notify"
          ];
          group = "CloseWithQ";
          callback = {
            __raw = ''
              function(ev)
                vim.bo[ev.buf].buflisted = false
                vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = ev.buf, silent = true, desc = "关闭窗口" })
              end
            '';
          };
        }
        {
          # 跟随外部改动（pi / 其它 pane）：聚焦或空闲时检查文件时间戳
          event = [
            "FocusGained"
            "BufEnter"
            "CursorHold"
            "CursorHoldI"
          ];
          pattern = [ "*" ];
          callback = {
            __raw = "function() if vim.fn.mode() ~= 'c' then vim.cmd('checktime') end end";
          };
        }
        {
          # 终端窗口隐藏行号/signcolumn，减少视觉噪音
          event = [ "TermOpen" ];
          pattern = [ "*" ];
          group = "TermOpts";
          callback = {
            __raw = "function() vim.opt_local.number = false vim.opt_local.relativenumber = false vim.opt_local.signcolumn = 'no' end";
          };
        }
      ];
    };

    home.packages = with pkgs; [
      nil
      nixfmt
      shellcheck
    ];
  };
}
