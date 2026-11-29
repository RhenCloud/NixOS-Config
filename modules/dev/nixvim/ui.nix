{
  lib,
  config,
  ...
}:
with lib;
let
  cfg = config.rhen.nixvim;
in
{
  config = mkIf cfg.enable {
    # UI 交互层：跨层导航、开关面板、外部改动反馈、系统打开
    # 这些逻辑都只有几十行 Lua，不值得为它们各装一个插件。
    programs.nixvim.extraConfigLua = ''
      -- ── 跨层导航：nvim 窗口走到边缘后交给 herdr 相邻 pane ──────
      -- herdr 在没有邻居时返回 {"changed":false,"reason":"no_neighbor"}，
      -- 本身即安全 no-op，因此不需要预先探测。
      do
        local dirs = { h = "left", j = "down", k = "up", l = "right" }
        for key, dir in pairs(dirs) do
          vim.keymap.set("n", "<C-" .. key .. ">", function()
            local cur = vim.api.nvim_get_current_win()
            vim.cmd("wincmd " .. key)
            if vim.api.nvim_get_current_win() ~= cur then
              return
            end
            if vim.env.HERDR_ENV ~= "1" or vim.fn.executable("herdr") == 0 then
              return
            end
            vim.system({ "herdr", "pane", "focus", "--direction", dir, "--current" })
          end, { desc = "窗口/" .. dir .. "（边缘转 herdr pane）", silent = true })
        end
      end

      -- ── 平滑滚动：snacks.scroll 需显式启用 ─────────────────
      -- 它的 meta.needs_setup = true，光在 settings 里写 enabled = true
      -- 不会建 autocmd（Snacks.scroll.enabled 一直是 false，<leader>uS 成空开关）。
      -- 又因为 extraConfigLua 跑在 snacks.setup() 之前（那时 Snacks.config.scroll
      -- 还是空表），所以推迟到 VimEnter 再读配置并启用。
      vim.api.nvim_create_autocmd("VimEnter", {
        once = true,
        callback = function()
          local sc = Snacks.config.scroll or {}
          if sc.enabled and not vim.g.neovide then
            Snacks.scroll.enable()
          end
        end,
      })

      -- ── <leader>u：统一 UI 开关面板 ──────────────────────────
      -- Snacks.toggle 自带状态感知、which-key 图标与切换通知。
      do
        -- 选项类
        Snacks.toggle.option("wrap", { name = "自动换行" }):map("<leader>uw")
        Snacks.toggle.option("list", { name = "不可见字符" }):map("<leader>ul")
        Snacks.toggle.option("spell", { name = "拼写检查" }):map("<leader>us")
        Snacks.toggle.option("cursorline", { name = "当前行高亮" }):map("<leader>uc")
        Snacks.toggle.option("foldenable", { name = "代码折叠" }):map("<leader>uf")
        Snacks.toggle.line_number({ name = "行号" }):map("<leader>un")
        -- 插件类
        Snacks.toggle.diagnostics({ name = "诊断" }):map("<leader>ud")
        Snacks.toggle.inlay_hints({ name = "Inlay Hints" }):map("<leader>ui")
        Snacks.toggle.indent({ name = "缩进线" }):map("<leader>uI")
        Snacks.toggle.words({ name = "引用高亮" }):map("<leader>uW")
        Snacks.toggle.treesitter({ name = "Treesitter 高亮" }):map("<leader>uT")
        Snacks.toggle.scroll({ name = "平滑滚动" }):map("<leader>uS")
        Snacks.toggle.zen({ name = "专注模式" }):map("<leader>uz")
        Snacks.toggle.zoom({ name = "窗口放大" }):map("<leader>uZ")
        Snacks.toggle.animate({ name = "动画" }):map("<leader>uA")
        -- treesitter-context 没有内置 toggle，手搓一个
        local ctx = require("treesitter-context")
        Snacks.toggle.new({
          id = "ts_context",
          name = "上下文头",
          get = function()
            return ctx.enabled()
          end,
          set = function(state)
            if state then
              ctx.enable()
            else
              ctx.disable()
            end
          end,
        }):map("<leader>uC")
      end

      -- ── 外部改动重载提示 ────────────────────────────────────
      -- autoread + checktime 会自动重载，但没有反馈时容易误判内容为何变了。
      -- 400ms 聚合：git checkout 一次切多个文件只提示一条。
      do
        local pending, scheduled = {}, false
        vim.api.nvim_create_autocmd("FileChangedShellPost", {
          callback = function(ev)
            pending[#pending + 1] = vim.fn.fnamemodify(ev.file, ":t")
            if scheduled then
              return
            end
            scheduled = true
            vim.defer_fn(function()
              local names = table.concat(pending, ", ")
              pending, scheduled = {}, false
              vim.notify("已重载（外部修改）：" .. names, vim.log.levels.INFO)
            end, 400)
          end,
        })
      end

      -- ── Markdown：写长文档时默认软换行 ───────────────────
      -- render-markdown 自己管 conceallevel，这里只管换行与断词，
      -- 避免长中文/URL 一行撑到窗口外（打开其它文件不会继承）。
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "markdown", "gitcommit" },
        callback = function()
          vim.opt_local.wrap = true
          vim.opt_local.linebreak = true
        end,
      })

      -- ── gx：用系统程序打开光标下的 URL / 路径 ──────────────
      vim.keymap.set({ "n", "x" }, "gx", function()
        local target = vim.fn.expand("<cfile>")
        if target == "" then
          target = vim.fn.expand("<cWORD>")
        end
        vim.ui.open(target)
      end, { desc = "系统程序打开链接/文件" })
    '';
  };
}
