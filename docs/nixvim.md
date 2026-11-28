# Neovim（nixvim）使用指南

本仓库通过 **nixvim** 声明式管理 Neovim，配置位于 `modules/dev/nixvim/`，仅对启用
`rhencloud.nixvim.enable` 的用户/主机生效（当前：`rhencloud@nixos-desktop` 的 dev 角色）。

- 配色：**Dracula**（dracula-nvim，状态栏 lualine 同步）
- 文件浏览：**neo-tree** 常驻侧边栏文件树（VSCode 风格）
- 补全：**blink.cmp + LuaSnip**（friendly-snippets VSCode 合集）
- LSP：9 个 server 全部显式绑定 nixpkgs store 包，无运行时自动下载
- **snacks.nvim 全家桶**：dashboard 启动页、notifier、terminal、lazygit、indent、
  words、input、scratch、zen/zoom、bigfile、quickfile、statuscolumn
- IDE 化：面包屑（dropbar）、LSP 折叠（nvim-ufo）、harpoon 文件跳转、yanky
  粘贴历史、DAP 调试、grug-far 搜索替换、neo-tree
- 会话项目化：**project.nvim + persistence.nvim**（项目列表 + 按目录/分支存会话）
- 中文输入：**rime.nvim**（编辑器内 Rime，配合系统 fcitx5 双保险）

按键约定：`<leader>` = **空格**，`<localleader>` = **`\`**。

---

## 目录

- [文件与编辑](#文件与编辑)
- [补全与 snippet](#补全与-snippet)
- [LSP 与诊断](#lsp-与诊断)
- [格式化与 lint](#格式化与-lint)
- [Telescope 搜索](#telescope-搜索)
- [Git](#git)
- [Buffer 与窗口](#buffer-与窗口)
- [终端（toggleterm）](#终端toggleterm)
- [窗口内搜索（flash）](#窗口内搜索flash)
- [IDE 化能力](#ide-化能力)
- [调试（DAP）](#调试dap)
- [中文输入（rime）](#中文输入rime)
- [其他内置能力](#其他内置能力)
- [语言支持矩阵](#语言支持矩阵)
- [配置结构](#配置结构)
- [常见问题](#常见问题)

---

## 文件与编辑

| 快捷键          | 功能                                        |
| --------------- | ------------------------------------------- |
| `<leader>e`     | neo-tree 文件树开关                         |
| `<leader>E`     | 聚焦文件树                                  |
| `<leader>w`     | 保存（`:write`）                            |
| `<C-s>`         | 保存（n / i / v 模式均可）                  |
| `<leader>qq`    | 退出当前窗口/缓冲区                         |
| `<Esc>`         | 清除搜索高亮（n 模式）                      |
| `<leader>cf`    | 用 conform 格式化当前缓冲                   |
| `<C-d>`/`<C-u>` | 半页滚动并居中（`zz`）                      |
| visual `p`      | 粘贴覆盖选中但**不污染默认寄存器**          |
| visual `J`/`K`  | 上/下移动选中行（自动对齐缩进）             |

编辑体验细节：

- 打开文件自动恢复上次光标位置（git 提交信息除外）
- 写入不存在目录的文件时自动创建目录
- `:s` 替换有**实时预览**（`inccommand=split`）
- `confirm` 开启：未保存退出时弹确认而不是报错
- `list` 开启：tab 显示为 `→`、尾随空格显示为 `·`
- **bigfile**：>1.5MB 的文件自动禁用重型功能（treesitter 等）
- **quickfile**：文件内容在插件加载完成前先渲染，感知启动更快

## 补全与 snippet

补全引擎为 **blink.cmp**（Rust fuzzy 后端，比 nvim-cmp 快且零配置下载）。

触发：插入模式下正常输入即弹菜单，文档悬浮窗自动跟随（200ms 延迟），
右上角有 ghost text 预览（灰字）。

| 快捷键            | 功能                                        |
| ----------------- | ------------------------------------------- |
| `<C-p>` / `<C-n>` | 补全菜单 上 / 下                            |
| `<CR>`            | 确认选中项（enter preset）                  |
| `<C-e>`           | 关闭菜单、原样输入                          |
| `<Tab>`           | snippet 跳到下一占位 → 无 snippet 则选下一项 |
| `<S-Tab>`         | snippet 跳回上一占位 → 无则选上一项          |
| `<C-Space>`       | 手动触发补全                                |

参数签名帮助由 blink 内置 signature 提供（输入函数参数时自动弹出浮窗）。

snippet 来源：friendly-snippets（全局 + 各语言）+ LSP snippet。

## LSP 与诊断

已启用的 server（全部 nixpkgs 包直绑）：

| Server          | 语言         | 备注                                   |
| --------------- | ------------ | -------------------------------------- |
| `lua_ls`        | Lua          | 已声明 `vim` 全局，禁三方检查/遥测     |
| `nixd`          | Nix          | 格式化走 nixfmt                        |
| `bashls`        | Shell        |                                        |
| `pyright`       | Python       | 类型检查关闭（lint 交给 ruff）         |
| `ts_ls`         | JS / TS      |                                        |
| `rust_analyzer` | Rust         | `check = clippy`；工具链由 rustup 提供 |
| `clangd`        | C / C++      | 来自 clang-tools                       |
| `gopls`         | Go           | staticcheck + 自动补 import            |
| `jdtls`         | Java         |                                        |
| `typos_lsp`     | 几乎所有文本 | 拼写检查（Hint 级）                    |

缓冲区内按键：

| 快捷键           | 功能                                 |
| ---------------- | ------------------------------------ |
| `gd`             | 跳转定义                             |
| `gD`             | 查看引用                             |
| `gt`             | 跳转类型定义                         |
| `gi`             | 跳转实现                             |
| `K`              | 悬浮文档（hover）                    |
| `<leader>rn`     | 重命名符号（LSP 原生）               |
| `<leader>cr`     | **inc-rename**：重命名 + 实时预览    |
| `<leader>ca`     | 代码操作（n 与 x 模式均可）          |
| `]d` / `[d`      | 下一 / 上一诊断                      |
| `gl`             | 浮窗查看本行完整诊断                 |
| `<leader>cg`     | **neogen**：为光标处函数生成文档注释 |

诊断呈现：**lsp-lines** 在当前行内联展示诊断详情，其他行只有行首 sign
（`only_current_line`，不刷屏）。`float.border = rounded`、按严重度排序。

## 格式化与 lint

**conform.nvim**：保存自动格式化（`format_on_save`，formatter 优先、LSP 兜底，超时 1s）。

| 类型                        | 格式化工具（store 直绑） |
| --------------------------- | ------------------------ |
| Nix                         | nixfmt                   |
| Lua                         | stylua                   |
| Python                      | isort → black            |
| Rust                        | rustfmt（rustup 工具链） |
| Go                          | gofmt（go 工具链）       |
| JS/TS/JSON/YAML/MD/HTML/CSS | prettierd                |
| 其他                        | trim_whitespace          |

手动格式化：`<leader>cf`。

**nvim-lint**：保存时触发 lint：

| 类型       | linter |
| ---------- | ------ |
| Python     | ruff   |
| JavaScript | eslint |
| TypeScript | eslint |

## Telescope 搜索

已启用 **fzf-native** 扩展（C 实现的排序器，大项目 live_grep 提速明显）。

| 快捷键        | 功能                     |
| ------------- | ------------------------ |
| `<leader>ff`  | 文件查找                 |
| `<leader>fg`  | live_grep 全文搜索       |
| `<leader>fb`  | buffer 列表              |
| `<leader>fh`  | 帮助搜索                 |
| `<leader>fd`  | 诊断列表                 |
| `<leader>fr`  | **恢复上次搜索**         |
| `<leader>fo`  | 最近文件                 |
| `<leader>fk`  | 键位搜索（忘记按键用）   |
| `<leader>f/`  | 当前文件模糊搜索         |
| `<leader>fy`  | 粘贴历史（yanky）        |

依赖 ripgrep/fd 由 home 环境提供，已在 PATH。

## Git

### gitsigns（行内变更）

| 快捷键          | 功能             |
| --------------- | ---------------- |
| `]h` / `[h`     | 下 / 上一个 hunk |
| `<leader>gs`    | 暂存 hunk        |
| `<leader>gS`    | 暂存整个 buffer  |
| `<leader>gu`    | 撤销暂存         |
| `<leader>gb`    | 当前行 blame     |
| `<leader>gd`    | diff 当前文件    |
| `<leader>gD`    | 显示/隐藏删除行  |
| `<leader>gp`    | 预览 hunk        |

### lazygit（完整 Git UI，snacks.lazygit）

| 快捷键        | 功能                   |
| ------------- | ---------------------- |
| `<leader>gg`  | 打开 LazyGit           |
| `<leader>gf`  | 当前文件提交历史       |
| `<leader>gL`  | 仓库提交历史           |

snacks.lazygit 会自动按当前配色生成 lazygit 主题，并配置 nvim-remote：
在 lazygit 里按 e 编辑文件会直接跳回 nvim 窗口而不是开嵌套实例。

## Buffer 与窗口

| 快捷键            | 功能                                |
| ----------------- | ----------------------------------- |
| `]b` / `[b`       | 下 / 上一个 buffer                  |
| `<leader>bb`      | mini.pick 的 buffer 选择器          |
| `<leader>bd`      | 关闭当前 buffer                     |
| `<leader>bo`      | 关闭其他 buffer（只留当前）         |
| `<C-h/j/k/l>`     | 左/下/上/右 切换窗口（终端内也行）  |
| `<C-↑/↓/←/→>`     | 调整窗口高宽                        |
| `<leader>Wv`      | 垂直分屏                            |
| `<leader>Ws`      | 水平分屏                            |
| `<leader>Ww`      | 窗口等宽/等高等分                   |
| `<leader>Wo`      | 关闭其他窗口（只留当前）            |
| `<leader>Wh/Wl`   | 向左/右横滚                         |

注意：`<Tab>` / `<S-Tab>` **不再**用于切换 buffer（`<Tab>` 与 `<C-i>` 在终端里同键码，
占用它会废掉 jumplist 前进），改用 `]b` / `[b`。

`scrolloff=8`、`sidescrolloff=8`、`mouse=a`、`laststatus=3`（全局状态栏）已启用。
qf/help/man/checkhealth 等特殊窗口按 `q` 直接关闭。

## 终端（snacks.terminal）

| 快捷键        | 功能                            |
| ------------- | ------------------------------- |
| `<C-/>`       | 快速开关终端（n / t 模式均可）  |
| `<leader>tt`  | 浮动终端（圆角边框）            |
| `<leader>th`  | 底部横向终端                    |
| `<leader>tv`  | 右侧纵向终端                    |
| `<Esc>`       | t 模式退到 normal（不关窗口）   |
| 终端内 `q`    | 隐藏终端窗口（n 模式）          |

- interactive 默认开：启动即插入模式、进入 buffer 自动插入、进程退出自动关 buffer。
- 数字前缀可开多个终端：`2<C-/>` 开第二个独立终端。
- 终端窗口内自动隐藏行号/signcolumn。

## 窗口内搜索（flash）

| 快捷键 | 功能                                      |
| ------ | ----------------------------------------- |
| `s`    | flash 跳转（n / x / o 模式）              |
| `S`    | flash treesitter 节点选择（n / x / o）    |
| o 模式 `r` | flash remote 远程操作（如 `driw` 删除远端单词） |

普通 `/`、`?` 搜索后 `n` / `N` 自动居中（`zzzv`）。

## IDE 化能力

| 能力           | 实现          | 说明                                                        |
| -------------- | ------------- | ----------------------------------------------------------- |
| 面包屑导航     | dropbar       | winbar 显示 文件路径 > 符号层级，可点击下拉跳转（LSP 驱动） |
| 选中高亮       | snacks.words  | 高亮当前单词所有出现处，`]]`/`[[` 在引用间跳转              |
| 代码折叠       | nvim-ufo      | LSP 驱动的折叠，带行数预览；`za` 切换，`zR`/`zM` 全开/全关  |
| 文件钉板       | harpoon       | 核心文件一键跳转，见下                                      |
| 粘贴历史       | yanky         | `<leader>fy` 打开粘贴历史（telescope），持久化到 shada      |
| 搜索替换       | grug-far      | 项目级结构化搜索替换，见下                                  |
| 重命名预览     | inc-rename    | `<leader>cr` 输入新名字时实时预览所有改动                   |
| TODO 面板      | trouble       | `<leader>xt` 列出所有 TODO/FIXME/NOTE                       |
| 文件树         | neo-tree      | `<leader>e` 开关，`<leader>E` 聚焦；跟随当前文件高亮        |
| 临时缓冲区     | snacks.scratch| `<leader>.` 开关，`<leader>S` 选择历史 scratch              |
| 专注模式       | snacks.zen    | `<leader>zz` zen、`<leader>zm` 当前窗口全屏放大             |
| 通知历史       | snacks.notifier| `<leader>n` 查看通知历史                                   |
| 启动页         | snacks.dashboard| 见下「启动页与会话」                                      |

harpoon：

| 快捷键           | 功能              |
| ---------------- | ----------------- |
| `<leader>ha`     | 把当前文件加入列表 |
| `<leader>hh`     | 打开 harpoon 菜单 |
| `<leader>h1`~`h4` | 跳到第 1~4 个文件 |

grug-far：

| 快捷键       | 功能                             |
| ------------ | -------------------------------- |
| `<leader>sr` | 打开搜索替换面板（x 模式预填选中）|
| `<leader>sw` | 搜索替换光标下单词               |

## 调试（DAP）

基于 **nvim-dap + dap-ui + dap-virtual-text**：

- Rust / C / C++：codelldb（`lldb-dap`，store 直绑）
- Python：debugpy（dap-python，nixvim 自动包进 python3 环境）
- Go：delve（dap-go，工具链 go 模块提供）

| 快捷键        | 功能            |
| ------------- | --------------- |
| `<leader>db`  | 切换断点        |
| `<leader>dB`  | 条件断点        |
| `<leader>dc`  | 开始/继续调试   |
| `<leader>di`  | 步入            |
| `<leader>do`  | 步过            |
| `<leader>du`  | 步出            |
| `<leader>dt`  | 终止调试        |
| `<leader>dr`  | 调试 REPL       |
| `<leader>dl`  | 重跑上次调试    |
| `<leader>dU`  | 开关调试 UI     |

Rust/C 的 launch 配置会询问可执行文件路径（Rust 默认预填 `target/debug/`）。
首次 `<leader>dc` 时 dap-ui 自动打开。

## 中文输入（rime）

编辑器内嵌 **rime.nvim**（默认沿用 `~/.local/share/fcitx5/rime`，与系统 fcitx5
共用同一套 CloudKeyTao 词库），与系统 fcitx5 并行：

| 快捷键（插入模式） | 功能           |
| ------------------ | -------------- |
| `<C-^>`            | 中英文方案切换 |
| `<C-@>`            | 启用 rime      |
| `<C-_>`            | 禁用 rime      |

若与系统输入法冲突，以你当时聚焦的前端为准（GUI 内 rime，终端里走 fcitx5）。

## 启动页与会话（项目化）

不带文件参数启动 `nvim` 时进入 **snacks.dashboard**：左栏快捷操作、右栏最近文件
与最近项目（按 git 根目录聚合）。在 dashboard 里：

- `f/g/r/n/q` 查找文件 / 全文搜索 / 最近文件 / 新建 / 退出
- `p` 打开项目列表（也可随时用 `<leader>fp` / `:Telescope projects`）
- `s` 恢复当前目录会话
- 点击/回车某个项目项：自动 cd 到项目根目录，并**自动恢复该项目会话**
  （若该项目无会话则打开文件选择器）

会话由 **persistence.nvim** 管理，按「目录 + git 分支」保存：

| 快捷键        | 功能                       |
| ------------- | -------------------------- |
| `<leader>qs`  | 恢复当前目录会话           |
| `<leader>ql`  | 恢复上次会话（跨目录）     |
| `<leader>qd`  | 本次退出不保存会话         |

工作流建议：进项目目录直接 `nvim` → dashboard 按 `s`（或选项目）恢复全部窗口；
退出时会话自动保存（需至少 1 个文件 buffer 打开）。

## 其他内置能力

- **which-key**：leader 按住即显示键位提示。分组：`<leader>f` 查找 / `c` 代码 /
  `g` Git / `W` 窗口 / `x` 诊断 / `t` 终端 / `b` Buffer / `d` 调试 / `h` Harpoon /
  `s` 搜索替换 / `q` 会话，另有 `<localleader>`（语言）组。
- **mini.surround**：`sa`/`sd`/`sr` 增删换引号标签。
- **dial.nvim**：`<C-a>` / `<C-x>` 对数字/布尔/日期等递增/递减（覆盖了原生同键，
  visual 模式可用，`g<C-a>`/`g<C-x>` 做序列递增）。
- **snacks.indent + treesitter-context**：缩进参考线（含 scope 动画）+ 顶部上下文钉住；
  `\c`（localleader）开关上下文钉住。
- **todo-comments**：TODO/FIXME/NOTE 高亮 + sign，`<leader>xt` 列表面板。
- **snacks.notifier + fidget**：vim.notify 由 snacks 接管（`<leader>n` 看历史），
  fidget 只负责 LSP 进度。
- **snacks.input + telescope-ui-select**：`vim.ui.input`/`vim.ui.select` 全面美化。
- **render-markdown**：Markdown 标题/列表/代码块原地渲染。
- **autopairs**：括号自动配对。
- **colorizer**：CSS 颜色值染色。
- **byteCompileLua**：全部 lua 配置与插件字节码编译，启动提速。

## 语言支持矩阵

| 语言  | LSP           | 格式化      | lint   | 调试     | 工具链来源（dev.* 模块）        |
| ----- | ------------- | ----------- | ------ | -------- | ------------------------------- |
| Nix   | nixd          | nixfmt      | —      | —        | nixpkgs（含 Zed 用的 nil 保留） |
| Lua   | lua_ls        | stylua      | —      | —        | home 包                         |
| Python | pyright      | isort+black | ruff   | debugpy  | python315 + uv + ruff           |
| Rust  | rust_analyzer | rustfmt     | —      | codelldb | rustup（clippy 组件）           |
| Go    | gopls         | gofmt       | —      | delve    | go + gopls                      |
| C/C++ | clangd        | —           | —      | codelldb | clang/llvm                      |
| JS/TS | ts_ls         | prettierd   | eslint | —        | nodejs_latest + pnpm/bun        |
| Java  | jdtls         | —           | —      | —        | zulu17 + jdt-language-server    |
| Shell | bashls        | —           | —      | —        | bash-language-server            |
| 文本  | typos_lsp     | —           | 拼写   | —        | 所有上述文件类型                |

## 配置结构

```
modules/dev/nixvim/
├── home.nix       # 模块入口：rhen.nixvim.enable 开关 + 引入以下文件
├── core.nix       # leader、选项、autocmd（yank 高亮 / 恢复光标 / 自动 mkdir / q 关窗口等）
├── keymaps.nix    # 全部普通键位（唯一事实源）
├── plugins.nix    # 通用插件 + IDE 插件（blink/telescope/dap/ufo/harpoon/...）
├── languages.nix  # treesitter、LSP servers+settings、diagnostic、conform、lint、typos_lsp
├── rime.nix       # rime.nvim（手搓 derivation，升级时最易碎）
└── neovide.nix    # Neovide GUI 设置（字体 Maple Mono NF CN 等）
```

改完用 `nix build .#homeConfigurations.rhencloud@nixos-desktop.activationPackage`
+ `nix flake check` 验证，再自行 switch。

## 常见问题

**Q：Oil 去哪了？**
A：已用 neo-tree 常驻侧边栏替代（VSCode 风格）。`<leader>e` 开关、`<leader>E` 聚焦。
neo-tree 也接管了 netrw，`nvim <目录>` 直接开树。若怀念 buffer 式文件编辑，
可以在树里用默认键位操作（`a` 新建、`d` 删除、`r` 改名、`x` 剪切、`c` 复制、`p` 粘贴）。

**Q：`<Tab>` 怎么不切 buffer 了？**
A：`<Tab>` 和 `<C-i>` 在终端里是同一键码，映射它会永久废掉 jumplist 前进。
改用 `]b` / `[b` 切换 buffer，补全菜单里的 Tab 行为不变。

**Q：保存键为什么是 `<leader>w` 和 `<C-s>` 两个？**
A：`<C-s>` 是 IDE 用户的主肌肉记忆（三种模式通用），`<leader>w` 保留给 vim 习惯。
两者任选。注意 `<leader>w` 不再是「窗口」前缀——窗口操作移到了 `<leader>W`。
另外 `<leader>q` 现在是会话组前缀，退出用 `<leader>qq`。

**Q：终端里 Esc 不关窗口了？**
A：是的，`<Esc>` 现在只退出 terminal-insert 模式（这是它的本职）。关窗口先 Esc
再 `<leader>q` 或 `:close`。原来 `<Esc><Esc>` 直接关窗口会吞掉 TUI 程序的 Esc。

**Q：`<leader>rn` 和 `<leader>cr` 都能重命名，区别是？**
A：`<leader>rn` 走 nvim 原生输入框；`<leader>cr`（inc-rename）输入时**实时预览**
所有将被改动的位置（依赖 `inccommand`），推荐用后者。

**Q：Java 的 `jdtls` 起不来 / 报找不到 JAVA_HOME？**
A：dev.java 已设 `JAVA_HOME=zulu17`，若终端里启动 nvim 前未加载该环境变量，先
java17 相关 profile 生效（重新登录 shell）再试。

**Q：编辑器内打字英文正常，中文不上屏？**
A：先按 `<C-^>` 切换 rime 方案；仍无则在系统层切 fcitx5。rime 与 fcitx5 二选一同时用即可，
GUI 程序（Neovide）走 rime，tty/终端走 fcitx5。

**Q：升级 nixpkgs / nixvim 后 nvim 挂了？**
A：按脆弱度顺序排查：`rime.nix`（手搓 xmake derivation，头号嫌疑）→ DAP 适配器
（lldb 的 `lldb-dap` 可执行名偶尔变动）→ 插件 API 变动（blink 配置、ufo provider）。
可先注释对应模块 build 验证再逐个恢复。

**Q：想临时用一个不带任何插件的 nvim？**
A：`nix run nixpkgs#neovim` 不会读取 nixvim 生成配置（其配置经 XDG_CONFIG_HOME 下
`nvim/` 链接），但要完全干净用 `nvim --clean`。
