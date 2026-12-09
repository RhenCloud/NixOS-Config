{ config, lib, ... }:
with lib;
mkIf config.rhen.nixvim.enable {
  programs.nixvim.keymaps = [
    # ── 基础编辑 ─────────────────────────────────────────
    {
      mode = "n";
      key = "<Esc>";
      action = "<cmd>nohlsearch<CR>";
      options.desc = "清除搜索高亮";
    }
    {
      mode = [
        "n"
        "i"
        "v"
      ];
      key = "<C-s>";
      action = {
        __raw = ''
          function()
            if vim.fn.mode() ~= "n" then
              vim.cmd("stopinsert")
            end
            vim.cmd("write")
          end
        '';
      };
      options.desc = "保存";
    }
    {
      mode = "n";
      key = "<leader>w";
      action = "<cmd>w<CR>";
      options.desc = "保存";
    }
    # <leader>q 是会话组前缀，退出用 qq
    {
      mode = "n";
      key = "<leader>qq";
      action = "<cmd>q<CR>";
      options.desc = "退出当前窗口";
    }
    {
      mode = "n";
      key = "<leader>qs";
      action = {
        __raw = "function() require('persistence').load() end";
      };
      options.desc = "恢复当前目录会话";
    }
    {
      mode = "n";
      key = "<leader>ql";
      action = {
        __raw = "function() require('persistence').load({ last = true }) end";
      };
      options.desc = "恢复上次会话";
    }
    {
      mode = "n";
      key = "<leader>qd";
      action = {
        __raw = "function() require('persistence').stop() end";
      };
      options.desc = "本次退出不保存会话";
    }
    {
      mode = "n";
      key = "<leader>fp";
      action = {
        __raw = "function() require('snacks').picker.projects() end";
      };
      options.desc = "项目列表";
    }
    {
      mode = "n";
      key = "<leader>e";
      action = {
        __raw = "function() require('snacks').explorer() end";
      };
      options.desc = "文件浏览器 (snacks.explorer)";
    }
    {
      mode = "n";
      key = "<leader>ge";
      action = {
        __raw = "function() require('snacks').picker.git_status() end";
      };
      options.desc = "Git 状态文件列表";
    }
    {
      # 开关 edgy 边栏（全部钉住视图）
      mode = "n";
      key = "<leader>ue";
      action = {
        __raw = "function() require('edgy').toggle() end";
      };
      options.desc = "开关全部边栏 (edgy)";
    }
    {
      mode = "n";
      key = "<leader>fE";
      action = {
        __raw = "function() require('snacks').explorer.reveal() end";
      };
      options.desc = "文件浏览器中定位当前文件";
    }
    # visual 粘贴不污染默认寄存器
    {
      mode = "x";
      key = "p";
      action = "\"_dP";
      options.desc = "粘贴（不覆盖寄存器）";
    }
    {
      mode = "v";
      key = "J";
      action = ":m '>+1<CR>gv=gv";
      options.desc = "下移选中行";
    }
    {
      mode = "v";
      key = "K";
      action = ":m '<-2<CR>gv=gv";
      options.desc = "上移选中行";
    }
    {
      mode = "n";
      key = "<C-d>";
      action = "<C-d>zz";
      options.desc = "下翻半页";
    }
    {
      mode = "n";
      key = "<C-u>";
      action = "<C-u>zz";
      options.desc = "上翻半页";
    }
    {
      mode = "n";
      key = "n";
      action = "nzzzv";
      options = {
        desc = "下一个匹配";
        nowait = true;
      };
    }
    {
      mode = "n";
      key = "N";
      action = "Nzzzv";
      options = {
        desc = "上一个匹配";
        nowait = true;
      };
    }

    # 窗口导航（<C-h/j/k/l>）定义在 ui.nix：走到边缘会自动转给 herdr 相邻 pane

    # ── 窗口尺寸调整 ──────────────────────────────────────
    {
      mode = "n";
      key = "<C-Up>";
      action = "<cmd>resize +2<CR>";
      options.desc = "增高";
    }
    {
      mode = "n";
      key = "<C-Down>";
      action = "<cmd>resize -2<CR>";
      options.desc = "减高";
    }
    {
      mode = "n";
      key = "<C-Left>";
      action = "<cmd>vertical resize -2<CR>";
      options.desc = "减宽";
    }
    {
      mode = "n";
      key = "<C-Right>";
      action = "<cmd>vertical resize +2<CR>";
      options.desc = "增宽";
    }

    # ── 窗口管理（<leader>W 前缀）──────────────────────────
    {
      mode = "n";
      key = "<leader>Wv";
      action = "<cmd>vsplit<CR>";
      options.desc = "垂直分屏";
    }
    {
      mode = "n";
      key = "<leader>Ws";
      action = "<cmd>split<CR>";
      options.desc = "水平分屏";
    }
    {
      mode = "n";
      key = "<leader>Ww";
      action = "<C-w>=";
      options.desc = "窗口等宽/等高等分";
    }
    {
      mode = "n";
      key = "<leader>Wo";
      action = "<cmd>only<CR>";
      options.desc = "关闭其他窗口";
    }
    {
      mode = "n";
      key = "<leader>Wh";
      action = "zH";
      options.desc = "向左横滚";
    }
    {
      mode = "n";
      key = "<leader>Wl";
      action = "zL";
      options.desc = "向右横滚";
    }

    # ── 诊断与 Trouble ───────────────────────────────────
    {
      mode = "n";
      key = "gl";
      action = {
        __raw = "function() vim.diagnostic.open_float() end";
      };
      options.desc = "查看本行诊断";
    }
    {
      mode = "n";
      key = "<leader>xx";
      action = "<cmd>Trouble diagnostics toggle<CR>";
      options.desc = "诊断面板";
    }
    {
      mode = "n";
      key = "<leader>xX";
      action = "<cmd>Trouble diagnostics toggle filter.buf=0<CR>";
      options.desc = "当前文件诊断";
    }
    {
      mode = "n";
      key = "<leader>xt";
      action = "<cmd>Trouble todo toggle<CR>";
      options.desc = "TODO 列表";
    }
    {
      # 符号大纲钉在 edgy 右栏，focus=false 开关不抢焦点
      mode = "n";
      key = "<leader>xs";
      action = "<cmd>Trouble symbols toggle focus=false win.position=right<CR>";
      options.desc = "符号大纲 (右栏)";
    }
    {
      mode = "n";
      key = "<leader>cs";
      action = "<cmd>Trouble symbols toggle<CR>";
      options.desc = "符号列表";
    }

    # ── LSP 补充（visual code action、实时预览重命名）──────
    {
      mode = "x";
      key = "<leader>ca";
      action = {
        __raw = "function() vim.lsp.buf.code_action() end";
      };
      options.desc = "代码操作（选中范围）";
    }
    {
      mode = "n";
      key = "<leader>cr";
      action = ":IncRename ";
      options.desc = "重命名符号（实时预览）";
    }

    # ── Gitsigns ──────────────────────────────────────────
    {
      mode = "n";
      key = "]h";
      action = "<cmd>Gitsigns next_hunk<CR>";
      options.desc = "下一个 hunk";
    }
    {
      mode = "n";
      key = "[h";
      action = "<cmd>Gitsigns prev_hunk<CR>";
      options.desc = "上一个 hunk";
    }
    {
      mode = "n";
      key = "<leader>gs";
      action = "<cmd>Gitsigns stage_hunk<CR>";
      options.desc = "暂存 hunk";
    }
    {
      mode = "n";
      key = "<leader>gS";
      action = "<cmd>Gitsigns stage_buffer<CR>";
      options.desc = "暂存整个 buffer";
    }
    {
      mode = "n";
      key = "<leader>gu";
      action = "<cmd>Gitsigns undo_stage_hunk<CR>";
      options.desc = "撤销暂存";
    }
    {
      mode = "n";
      key = "<leader>gb";
      action = "<cmd>Gitsigns blame_line<CR>";
      options.desc = "当前行 blame";
    }
    {
      mode = "n";
      key = "<leader>gd";
      action = "<cmd>Gitsigns diffthis<CR>";
      options.desc = "diff 当前文件";
    }
    {
      mode = "n";
      key = "<leader>gD";
      action = "<cmd>Gitsigns toggle_deleted<CR>";
      options.desc = "显示/隐藏删除行";
    }
    {
      mode = "n";
      key = "<leader>gp";
      action = "<cmd>Gitsigns preview_hunk<CR>";
      options.desc = "预览 hunk";
    }
    {
      mode = "n";
      key = "<leader>gg";
      action = {
        __raw = "function() require('snacks').lazygit() end";
      };
      options.desc = "LazyGit";
    }
    {
      mode = "n";
      key = "<leader>gf";
      action = {
        __raw = "function() require('snacks').lazygit.log_file() end";
      };
      options.desc = "当前文件提交历史";
    }
    {
      mode = "n";
      key = "<leader>gL";
      action = {
        __raw = "function() require('snacks').lazygit.log() end";
      };
      options.desc = "仓库提交历史";
    }

    # ── Flash ─────────────────────────────────────────────
    {
      mode = [
        "n"
        "x"
        "o"
      ];
      key = "s";
      action = {
        __raw = "function() require('flash').jump() end";
      };
      options.desc = "Flash 跳转";
    }
    {
      mode = [
        "n"
        "x"
        "o"
      ];
      key = "S";
      action = {
        __raw = "function() require('flash').treesitter() end";
      };
      options.desc = "Flash Treesitter";
    }
    {
      # flash remote 的正确姿势是 operator-pending 的 r
      mode = "o";
      key = "r";
      action = {
        __raw = "function() require('flash').remote() end";
      };
      options.desc = "Flash 远程操作";
    }

    # ── snacks.terminal ──────────────────────────────────
    {
      mode = "n";
      key = "<leader>tt";
      action = {
        __raw = "function() require('snacks').terminal(nil, { win = { position = 'float', border = 'rounded' } }) end";
      };
      options.desc = "浮动终端";
    }
    {
      mode = "n";
      key = "<leader>th";
      action = {
        __raw = "function() require('snacks').terminal(nil, { win = { position = 'bottom' } }) end";
      };
      options.desc = "横向终端";
    }
    {
      mode = "n";
      key = "<leader>tv";
      action = {
        __raw = "function() require('snacks').terminal(nil, { win = { position = 'right' } }) end";
      };
      options.desc = "纵向终端";
    }
    {
      mode = [
        "n"
        "t"
      ];
      key = "<C-/>";
      action = {
        __raw = "function() require('snacks').terminal() end";
      };
      options.desc = "快速开关终端";
    }
    {
      # 多数终端把 <C-/> 发成 <C-_>，两者都映射才能在终端版 nvim 生效
      # （插入模式的 <C-_> 仍归 rime 用于禁用输入法）
      mode = [
        "n"
        "t"
      ];
      key = "<C-_>";
      action = {
        __raw = "function() require('snacks').terminal() end";
      };
      options.desc = "which_key_ignore";
    }
    # ── Markdown ────────────────────────────────────────
    {
      mode = "n";
      key = "<leader>mp";
      action = "<cmd>MarkdownPreviewToggle<CR>";
      options.desc = "浏览器预览开关";
    }
    {
      mode = "n";
      key = "<leader>mr";
      action = "<cmd>RenderMarkdown toggle<CR>";
      options.desc = "编辑器内渲染开关";
    }
    # ── snacks 其他模块 ──────────────────────────────────
    {
      mode = "n";
      key = "<leader>.";
      action = {
        __raw = "function() require('snacks').scratch() end";
      };
      options.desc = "临时缓冲区开关";
    }
    {
      mode = "n";
      key = "<leader>S";
      action = {
        __raw = "function() require('snacks').scratch.select() end";
      };
      options.desc = "选择临时缓冲区";
    }
    {
      mode = "n";
      key = "<leader>n";
      action = {
        __raw = "function() require('snacks').notifier.show_history() end";
      };
      options.desc = "通知历史";
    }
    {
      mode = "n";
      key = "<leader>zz";
      action = {
        __raw = "function() require('snacks').zen() end";
      };
      options.desc = "专注模式 (zen)";
    }
    {
      mode = "n";
      key = "<leader>zm";
      action = {
        __raw = "function() require('snacks').zen.zoom() end";
      };
      options.desc = "窗口放大 (zoom)";
    }
    {
      mode = "n";
      key = "<leader>zp";
      action = {
        __raw = "function() require('ufo').peekFoldedLinesUnderCursor() end";
      };
      options.desc = "预览折叠内容";
    }
    # snacks.words：引用间跳转
    {
      mode = "n";
      key = "]]";
      action = {
        __raw = "function() require('snacks').words.jump(vim.v.count1) end";
      };
      options.desc = "下一个引用";
    }
    {
      mode = "n";
      key = "[[";
      action = {
        __raw = "function() require('snacks').words.jump(-vim.v.count1) end";
      };
      options.desc = "上一个引用";
    }
    {
      # Esc 只负责退出 terminal-insert 模式，不再直接关窗口
      mode = "t";
      key = "<Esc>";
      action = "<C-\\><C-n>";
      options.desc = "退出终端 insert 模式";
    }
    {
      mode = "t";
      key = "<C-h>";
      action = "<cmd>wincmd h<CR>";
      options.desc = "左侧窗口";
    }
    {
      mode = "t";
      key = "<C-j>";
      action = "<cmd>wincmd j<CR>";
      options.desc = "下侧窗口";
    }
    {
      mode = "t";
      key = "<C-k>";
      action = "<cmd>wincmd k<CR>";
      options.desc = "上侧窗口";
    }
    {
      mode = "t";
      key = "<C-l>";
      action = "<cmd>wincmd l<CR>";
      options.desc = "右侧窗口";
    }

    # ── Buffer 导航（不占用 <Tab>，保留 <C-i> 跳跃前进）────
    # 与 bufferline.nvim 联动：直接操纵页签顺序
    {
      mode = "n";
      key = "]b";
      action = "<cmd>BufferLineCycleNext<CR>";
      options.desc = "下一个 buffer";
    }
    {
      mode = "n";
      key = "[b";
      action = "<cmd>BufferLineCyclePrev<CR>";
      options.desc = "上一个 buffer";
    }
    {
      mode = "n";
      key = "]B";
      action = "<cmd>BufferLineMoveNext<CR>";
      options.desc = "把当前 buffer 页签右移";
    }
    {
      mode = "n";
      key = "[B";
      action = "<cmd>BufferLineMovePrev<CR>";
      options.desc = "把当前 buffer 页签左移";
    }
    {
      mode = "n";
      key = "<leader>bd";
      action = "<cmd>bdelete<CR>";
      options.desc = "关闭当前 buffer";
    }
    {
      mode = "n";
      key = "<leader>bo";
      action = "<cmd>BufferLineCloseOthers<CR>";
      options.desc = "关闭其他 buffer";
    }
    {
      mode = "n";
      key = "<leader>bp";
      action = "<cmd>BufferLinePick<CR>";
      options.desc = "快速跳转页签（按字母）";
    }
    {
      mode = "n";
      key = "<leader>bP";
      action = "<cmd>BufferLineTogglePin<CR>";
      options.desc = "固定/取消固定当前页签";
    }
    {
      mode = "n";
      key = "<leader>bl";
      action = "<cmd>BufferLineCloseRight<CR>";
      options.desc = "关闭右侧全部 buffer";
    }
    {
      mode = "n";
      key = "<leader>bh";
      action = "<cmd>BufferLineCloseLeft<CR>";
      options.desc = "关闭左侧全部 buffer";
    }

    # ── snacks.picker 键位 ──────────────────────────────
    {
      mode = "n";
      key = "<leader>ff";
      action = {
        __raw = "function() require('snacks').picker.files() end";
      };
      options.desc = "查找文件";
    }
    {
      mode = "n";
      key = "<leader>fg";
      action = {
        __raw = "function() require('snacks').picker.grep() end";
      };
      options.desc = "全文搜索";
    }
    {
      mode = "n";
      key = "<leader>fb";
      action = {
        __raw = "function() require('snacks').picker.buffers() end";
      };
      options.desc = "Buffer 列表";
    }
    {
      mode = "n";
      key = "<leader>fh";
      action = {
        __raw = "function() require('snacks').picker.help() end";
      };
      options.desc = "帮助文档";
    }
    {
      mode = "n";
      key = "<leader>fc";
      action = {
        __raw = "function() require('snacks').picker.commands() end";
      };
      options.desc = "命令面板";
    }
    {
      mode = "n";
      key = "<leader>fd";
      action = {
        __raw = "function() require('snacks').picker.diagnostics() end";
      };
      options.desc = "诊断列表";
    }
    {
      mode = "n";
      key = "<leader>fr";
      action = {
        __raw = "function() require('snacks').picker.resume() end";
      };
      options.desc = "恢复上次搜索";
    }
    {
      mode = "n";
      key = "<leader>fo";
      action = {
        __raw = "function() require('snacks').picker.recent() end";
      };
      options.desc = "最近文件";
    }
    {
      mode = "n";
      key = "<leader>fk";
      action = {
        __raw = "function() require('snacks').picker.keymaps() end";
      };
      options.desc = "键位搜索";
    }
    {
      mode = "n";
      key = "<leader>f/";
      action = {
        __raw = "function() require('snacks').picker.lines() end";
      };
      options.desc = "当前文件行搜索";
    }
    {
      mode = "n";
      key = "<leader>fw";
      action = {
        __raw = "function() require('snacks').picker.grep_word() end";
      };
      options.desc = "搜索光标下单词";
    }
    {
      mode = "n";
      key = "<leader>fj";
      action = {
        __raw = "function() require('snacks').picker.jumps() end";
      };
      options.desc = "跳转列表";
    }
    {
      # snacks.picker 没有原生 yank 源；yanky 的 YankyRingHistory
      # 走 vim.ui.select，已自动被 snacks ui_select 接管
      mode = "n";
      key = "<leader>fy";
      action = "<cmd>YankyRingHistory<CR>";
      options.desc = "粘贴历史 (yanky)";
    }

    # ── Harpoon ───────────────────────────────────────────
    {
      mode = "n";
      key = "<leader>ha";
      action = {
        __raw = "function() require('harpoon'):list():add() end";
      };
      options.desc = "Harpoon 添加文件";
    }
    {
      mode = "n";
      key = "<leader>hh";
      action = {
        __raw = "function() local h = require('harpoon') h.ui:toggle_quick_menu(h:list()) end";
      };
      options.desc = "Harpoon 菜单";
    }
    {
      mode = "n";
      key = "<leader>h1";
      action = {
        __raw = "function() require('harpoon'):list():select(1) end";
      };
      options.desc = "Harpoon 文件 1";
    }
    {
      mode = "n";
      key = "<leader>h2";
      action = {
        __raw = "function() require('harpoon'):list():select(2) end";
      };
      options.desc = "Harpoon 文件 2";
    }
    {
      mode = "n";
      key = "<leader>h3";
      action = {
        __raw = "function() require('harpoon'):list():select(3) end";
      };
      options.desc = "Harpoon 文件 3";
    }
    {
      mode = "n";
      key = "<leader>h4";
      action = {
        __raw = "function() require('harpoon'):list():select(4) end";
      };
      options.desc = "Harpoon 文件 4";
    }

    # ── Grug-far 项目级搜索替换 ────────────────────────────
    {
      mode = "n";
      key = "<leader>sr";
      action = "<cmd>GrugFar<CR>";
      options.desc = "搜索替换 (grug-far)";
    }
    {
      mode = "x";
      key = "<leader>sr";
      action = "<cmd>GrugFar<CR>";
      options.desc = "搜索替换选中内容";
    }
    {
      mode = "n";
      key = "<leader>sw";
      action = {
        __raw = "function() require('grug-far').open({ prefills = { search = vim.fn.expand('<cword>') } }) end";
      };
      options.desc = "搜索替换光标下单词";
    }

    # ── 调试 (DAP) ────────────────────────────────────────
    {
      mode = "n";
      key = "<leader>db";
      action = {
        __raw = "function() require('dap').toggle_breakpoint() end";
      };
      options.desc = "切换断点";
    }
    {
      mode = "n";
      key = "<leader>dB";
      action = {
        __raw = "function() require('dap').set_breakpoint(vim.fn.input('条件: ')) end";
      };
      options.desc = "条件断点";
    }
    {
      mode = "n";
      key = "<leader>dc";
      action = {
        __raw = "function() require('dap').continue() end";
      };
      options.desc = "继续/开始调试";
    }
    {
      mode = "n";
      key = "<leader>di";
      action = {
        __raw = "function() require('dap').step_into() end";
      };
      options.desc = "步入";
    }
    {
      mode = "n";
      key = "<leader>do";
      action = {
        __raw = "function() require('dap').step_over() end";
      };
      options.desc = "步过";
    }
    {
      mode = "n";
      key = "<leader>du";
      action = {
        __raw = "function() require('dap').step_out() end";
      };
      options.desc = "步出";
    }
    {
      mode = "n";
      key = "<leader>dt";
      action = {
        __raw = "function() require('dap').terminate() end";
      };
      options.desc = "终止调试";
    }
    {
      mode = "n";
      key = "<leader>dr";
      action = {
        __raw = "function() require('dap').repl.toggle() end";
      };
      options.desc = "调试 REPL";
    }
    {
      mode = "n";
      key = "<leader>dl";
      action = {
        __raw = "function() require('dap').run_last() end";
      };
      options.desc = "重跑上次调试";
    }
    {
      mode = "n";
      key = "<leader>dU";
      action = {
        __raw = "function() require('dapui').toggle() end";
      };
      options.desc = "调试 UI";
    }

    # ── 折叠（nvim-ufo）：zR/zM 走 ufo API，不改写 foldlevel ──
    {
      mode = "n";
      key = "zR";
      action = {
        __raw = "function() require('ufo').openAllFolds() end";
      };
      options.desc = "展开全部折叠";
    }
    {
      mode = "n";
      key = "zM";
      action = {
        __raw = "function() require('ufo').closeAllFolds() end";
      };
      options.desc = "折叠全部";
    }
    {
      mode = "n";
      key = "zp";
      action = {
        __raw = "function() require('ufo').peekFoldedLinesUnderCursor() end";
      };
      options.desc = "预览折叠内容";
    }

    # ── localleader（\）───────────────────────────────────
    {
      mode = "n";
      key = "<localleader>c";
      action = "<cmd>TSContext toggle<CR>";
      options.desc = "Treesitter 上下文钉住 开/关";
    }

    # ── Dial 数字增减（覆盖原生 <C-a>/<C-x>，dial 的设计意图）──
    {
      mode = "n";
      key = "<C-a>";
      action = {
        __raw = "function() require('dial.map').manipulate('increment', 'normal') end";
      };
      options.desc = "递增（数字/布尔/日期等）";
    }
    {
      mode = "n";
      key = "<C-x>";
      action = {
        __raw = "function() require('dial.map').manipulate('decrement', 'normal') end";
      };
      options.desc = "递减（数字/布尔/日期等）";
    }
    {
      mode = "v";
      key = "<C-a>";
      action = {
        __raw = "function() require('dial.map').manipulate('increment', 'visual') end";
      };
      options.desc = "递增选中";
    }
    {
      mode = "v";
      key = "<C-x>";
      action = {
        __raw = "function() require('dial.map').manipulate('decrement', 'visual') end";
      };
      options.desc = "递减选中";
    }
    {
      mode = "n";
      key = "g<C-a>";
      action = {
        __raw = "function() require('dial.map').manipulate('increment', 'gnormal') end";
      };
      options.desc = "序列递增";
    }
    {
      mode = "n";
      key = "g<C-x>";
      action = {
        __raw = "function() require('dial.map').manipulate('decrement', 'gnormal') end";
      };
      options.desc = "序列递减";
    }
  ];
}
