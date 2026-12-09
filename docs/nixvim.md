# Neovim（nixvim）使用手册

本仓库通过 **nixvim** 声明式管理 Neovim，配置位于 `modules/dev/nixvim/`，仅对启用
`rhen.nixvim.enable` 的用户/主机生效（当前：`rhencloud@nixos-desktop` 的 dev 角色）。
目标是 **VSCode / Zed 式 IDE 体验**，同时保留 Vim 的模态编辑。

按键约定：`<leader>` = **空格**，`<localleader>` = **`\`**。
文中 `<C-x>` 表示 Ctrl+x，`<M-x>` 表示 Alt+x，`<S-x>` 表示 Shift+x，`<CR>` 是回车。

> 忘了按键？按下 `<leader>` 停一下，**which-key** 会弹出所有可用键位；
> 或 `<leader>fk` 模糊搜索全部键位（含描述）。

---

## 目录

1. [快速开始](#快速开始)
2. [界面布局](#界面布局)
3. [VSCode 用户速查表](#vscode-用户速查表)
4. [基础编辑](#基础编辑)
5. [文件浏览器（Snacks explorer）](#文件浏览器snacks-explorer)
6. [搜索与跳转（snacks.picker）](#搜索与跳转snackspicker)
7. [窗口内移动（flash）](#窗口内移动flash)
8. [补全与 snippet](#补全与-snippet)
9. [LSP：跳转、重构、诊断](#lsp跳转重构诊断)
10. [格式化与 lint](#格式化与-lint)
11. [诊断与列表面板（trouble）](#诊断与列表面板trouble)
12. [Git](#git)
13. [Buffer、窗口与边栏布局](#buffer窗口与边栏布局)
14. [终端](#终端)
15. [项目级搜索替换（grug-far）](#项目级搜索替换grug-far)
16. [代码折叠（nvim-ufo）](#代码折叠nvim-ufo)
17. [调试（DAP）](#调试dap)
18. [启动页、项目与会话](#启动页项目与会话)
19. [其他小工具](#其他小工具)
20. [中文输入（rime）](#中文输入rime)
21. [Neovide（GUI）](#neovidegui)
22. [典型工作流](#典型工作流)
23. [语言支持矩阵](#语言支持矩阵)
24. [配置结构与维护](#配置结构与维护)
25. [常见问题](#常见问题)

---

## 快速开始

### 安装 / 更新

配置随 Home Manager 一起部署：

```bash
nix run .#test -- nixos-desktop     # 临时激活，重启后失效（试新配置用）
nix run .#switch -- nixos-desktop   # 正式切换
```

`vi`、`vim`、`nvim` 都指向这份配置；GUI 版用 `neovide`。

### 第一次打开

1. 在项目根目录运行 `nvim`（不带文件），进入 **dashboard 启动页**。
2. 按 `f` 找文件，或 `s` 恢复这个目录上次的会话。
3. `<leader>e` 打开文件浏览器，`<leader>fk` 浏览全部键位。
4. 打开代码文件后，LSP 会自动启动。右下角 fidget 显示索引进度，结束后就能用
   `gd` 跳转、`K` 看文档。

### 健康检查

```vim
:checkhealth            " 全部检查
:checkhealth vim.lsp    " 当前 buffer 挂了哪些 LSP
:checkhealth snacks     " snacks 各模块状态
```

---

## 界面布局

由 **edgy.nvim** 管理左侧文件树、右侧与底部的钉住面板：

```text
┌──────────── bufferline.nvim：已打开 buffer 页签（Dracula 高亮）───────────────┐
│neo-tree 文件树│ dropbar 面包屑：路径 › 类 › 函数                     │ 符号大纲 │
│              │                                                      │ (trouble │
│   32 列宽    │                     编辑区                           │ symbols) │
│              │    左侧：snacks.statuscolumn（行号/git/诊断/折叠）    │ 调试变量 │
├──────────────┴──────────────────────────────────────────────────────────────────┤
│   底栏：trouble 诊断 / snacks 终端 / QuickFix / 调试 REPL / help                  │
└──────── lualine 全局状态栏（模式 / 分支 / 诊断 / 文件类型）────────────────────────┘
```

| 区域 | 内容                                              | 打开方式                   |
| ---- | ------------------------------------------------- | -------------------------- |
| 左栏 | neo-tree 文件树（32 列，q 关闭）                  | `<leader>e`                |
| 右栏 | 符号大纲；调试时的 dap-ui 变量 / 栈 / 断点 / 监视 | `<leader>xs`；调试自动打开 |
| 底栏 | trouble 诊断、终端、quickfix、调试 REPL、help     | `<leader>xx` / `<C-/>` 等  |
| 全部 | 一键收起 / 展开所有钉住面板                       | `<leader>ue`               |

钉住面板（右栏 / 底栏）的通用键位（edgy 提供）：

| 键位                | 功能                         |
| ------------------- | ---------------------------- |
| `q`                 | 关闭当前面板窗口             |
| `<C-q>`             | 隐藏当前面板窗口（保留状态） |
| `Q`                 | 关闭整条边栏（如整个右栏）   |
| `]w` / `[w`         | 同一边栏内下 / 上一个窗口    |
| `]W` / `[W`         | 下 / 上一条边栏              |
| `<C-w>>` / `<C-w><` | 加宽 / 收窄边栏              |
| `<C-w>+` / `<C-w>-` | 加高 / 降低边栏              |
| `<C-w>=`            | 恢复默认尺寸                 |

> 钉住面板设置了 winfixwidth，**鼠标拖拽调宽不可用**（edgy 的既定限制），
> 请用上面的 `<C-w>` 键位。

### 跨层导航（nvim ↔ herdr）

`<C-h/j/k/l>` 先在本层窗口间移动；**本层已经没有那个方向的窗口时**，自动调用
`herdr pane focus` 把光标送到相邻 pane（比如从 nvim 最右窗口直接进 pi 的 pane）。
不在 herdr 里时自动退化为普通 `wincmd`，无需任何开关。

实现见 `modules/dev/nixvim/ui.nix`（约 20 行 Lua，不依赖插件）。

### UI 开关面板（`<leader>u`）

统一用 `Snacks.toggle`，状态会直接显示在 which-key 里：

| 键   | 开关       | 键   | 开关                           |
| ---- | ---------- | ---- | ------------------------------ |
| `uw` | 自动换行   | `ud` | 诊断                           |
| `ul` | 不可见字符 | `ui` | Inlay Hints                    |
| `us` | 拼写检查   | `uI` | 缩进线                         |
| `uc` | 当前行高亮 | `uW` | 引用高亮                       |
| `uf` | 代码折叠   | `uT` | Treesitter 高亮                |
| `un` | 行号       | `uS` | 平滑滚动                       |
| `uz` | 专注模式   | `uZ` | 窗口放大                       |
| `uA` | 动画       | `uC` | 上下文头（treesitter-context） |

`uw` / `ul` / `us` / `uc` / `uf` 作用于 buffer，其余为全局。

平滑滚动细节：

- 终端只能整行插值，这是硬上限：Neovide 是像素级插值，所以「一模一样」做不到。
  能调的只有帧数和时长，策略是 **帧多、总时长短**（120ms 内约 40 帧）。
- 参数在 `plugins.nix` 的 `plugins.snacks.settings.scroll`：
  `animate.duration.step` 越小帧越多（更顺但更吃 CPU），`total` 是总时长。
- 长按 `<C-d>` 切到更快的 `animate_repeat`（60ms），不会拖成慢动作。
- **Neovide 下自动让位**：`neovide.nix` 在 `VimEnter` 时设 `vim.g.snacks_scroll = false`，
  避免 Neovide 原生滚动再叠一层动画。
- 改完要**重启 nvim server**（`edit` 共享的 server 不会自动重读 init.lua），
  否则看到的还是旧行为。

### 外部改动自动重载

`autoread` + `checktime`：pi / git 改了磁盘文件后 nvim 自动重载，并弹一条
「已重载（外部修改）：a.nix, b.lua」。400ms 内多个文件只提示一次
（`git checkout` 切一堆文件不会刷屏）。

### 系统打开

`gx`（normal / visual）用 `vim.ui.open` 打开光标下的 URL 或路径。

---

## VSCode 用户速查表

| VSCode                    | 本配置                      | 说明                            |
| ------------------------- | --------------------------- | ------------------------------- |
| `Ctrl+P` 快速打开         | `<leader>ff`                | 模糊查找文件                    |
| `Ctrl+Shift+F` 全局搜索   | `<leader>fg`                | ripgrep 全文搜索                |
| `Ctrl+Shift+H` 全局替换   | `<leader>sr`                | grug-far 面板                   |
| `Ctrl+Shift+P` 命令面板   | `<leader>fk` / `:`          | 键位搜索 / 命令行               |
| `Ctrl+B` 侧边栏           | `<leader>e`                 | 文件浏览器开关                  |
| `Ctrl+Shift+E` 资源管理器 | `<leader>e` / `<leader>fE`  | 打开浏览器 / 定位当前文件       |
| `Ctrl+Shift+G` 源代码管理 | `<leader>gg` / `<leader>ge` | lazygit / Git 状态文件列表      |
| `` Ctrl+` `` 终端         | `<C-/>`                     | 底部终端开关                    |
| `Ctrl+S` 保存             | `<C-s>`                     | n / i / v 模式都可用            |
| `F12` 转到定义            | `gd`                        |                                 |
| `Shift+F12` 查找引用      | `gD`                        | 注意：不是 Vim 原生的「跳声明」 |
| `F2` 重命名               | `<leader>cr`                | 带实时预览                      |
| `Ctrl+.` 快速修复         | `<leader>ca`                | 代码操作                        |
| `Ctrl+Shift+O` 转到符号   | `<leader>cs` / `<leader>xs` | 符号列表 / 右栏大纲             |
| `Ctrl+Shift+M` 问题面板   | `<leader>xx`                | trouble 诊断                    |
| `F8` 下一个问题           | `]d` / `[d`                 |                                 |
| `Ctrl+/` 注释             | `gcc` / visual `gc`         | Comment.nvim                    |
| `Alt+↑/↓` 移动行          | visual `J` / `K`            | 先 `V` 选行                     |
| `Ctrl+D` 多选下一个       | `<leader>sw` 或 `:s`        | Vim 里批量改名一般用 LSP 重命名 |
| `Ctrl+Tab` 切换文件       | `]b` / `[b` / `<leader>fb`  |                                 |
| `Ctrl+W` 关闭标签         | `<leader>bd`                |                                 |
| `F5` 开始调试             | `<leader>dc`                |                                 |
| `F9` 断点                 | `<leader>db`                |                                 |
| `F10` / `F11` 单步        | `<leader>do` / `<leader>di` | 步过 / 步入                     |
| 禅模式                    | `<leader>zz`                |                                 |

---

## 基础编辑

| 键位               | 模式  | 功能                                             |
| ------------------ | ----- | ------------------------------------------------ |
| `<C-s>`            | n/i/v | 保存（插入模式下会先退回 normal）                |
| `<leader>w`        | n     | 保存                                             |
| `<leader>qq`       | n     | 退出当前窗口（有未保存修改会弹确认）             |
| `<Esc>`            | n     | 清除搜索高亮                                     |
| `<C-d>` / `<C-u>`  | n     | 半页滚动并把光标居中                             |
| `n` / `N`          | n     | 下 / 上一个搜索结果并居中                        |
| `p`                | x     | 粘贴覆盖选区，**不覆盖默认寄存器**（可连续粘贴） |
| `J` / `K`          | v     | 选中行下移 / 上移，自动重新缩进                  |
| `<C-a>` / `<C-x>`  | n/v   | 智能递增 / 递减（dial.nvim，见下）               |
| `gcc` / `gc{动作}` | n     | 行注释当前行 / 按动作注释（如 `gcip` 注释段落）  |
| `gbc` / `gb{动作}` | n     | 块注释                                           |
| `gc` / `gb`        | x     | 注释选区（行 / 块）                              |
| `gx`               | n/x   | 用系统程序打开光标下 URL / 路径                  |

### 包围符号（mini.surround，`gs` 前缀）

| 键位               | 功能                    | 例子                                    |
| ------------------ | ----------------------- | --------------------------------------- |
| `gsa{动作}{符号}`  | 添加包围                | `gsaiw"`：给单词加双引号                |
| `gsd{符号}`        | 删除包围                | `gsd(`：删掉外层括号                    |
| `gsr{旧}{新}`      | 替换包围                | `gsr"'`：双引号换成单引号               |
| `gsf` / `gsF`      | 跳到下 / 上一个包围符号 |                                         |
| `gsh{符号}`        | 高亮包围                |                                         |
| visual `gsa{符号}` | 给选区加包围            | `V` 选中后 `gsa<div>`（支持 HTML 标签） |

> 前缀是 `gs` 而不是 mini 默认的 `s`，因为 `s` 被 flash 跳转占用。

### dial.nvim 递增递减

`<C-a>` / `<C-x>` 不只作用于数字，也能切换 `true`↔`false`、日期、十六进制、
semver 等。visual 模式选多行后按 `g<C-a>`，生成递增序列（1, 2, 3…）。

### 自动行为

- **恢复光标**：重新打开文件时回到上次位置（git 提交信息除外）。
- **自动建目录**：`:w path/to/new/file` 时自动创建不存在的父目录。
- **复制高亮**：yank 的区域会闪一下。
- **`:s` 实时预览**：输入替换命令时，下方分屏显示所有改动（`inccommand=split`）。
- **未保存确认**：`:q` 时如果有修改，会弹出确认而不是报错。
- **不可见字符**：tab 显示为 `→`，行尾空格显示为 `·`。
- **系统剪贴板**：`y` / `p` 直接与系统剪贴板互通（wl-copy）。
- **持久撤销**：关闭文件后 `u` 仍能撤销上次会话的修改。
- **大文件保护**：大于 1.5MB 的文件自动关闭 treesitter、LSP 等重型功能。
- **autopairs**：括号、引号自动配对。

---

## 文件浏览器（Snacks explorer）

`<leader>e` 打开 **Snacks explorer**。它本质是一个 picker：全宽浮层、`q` / `Esc` 关闭，
**不占固定左栏**。以目录启动 nvim 时也会自动打开（已接管 netrw）。

### 打开与定位

| 键位          | 功能                                     |
| ------------- | ---------------------------------------- |
| `<leader>e`   | 开关文件浏览器                           |
| `<leader>fE`  | 定位当前文件（展开所在目录并高亮）       |
| `<leader>ge`  | Git 状态文件列表（picker）               |
| `nvim <目录>` | 直接以该目录打开文件浏览器（接管 netrw） |

### 浏览与导航

| 键位         | 功能                               |
| ------------ | ---------------------------------- |
| `<CR>` / `l` | 打开文件 / 展开折叠目录            |
| `h`          | 折叠目录                           |
| `<BS>`       | 上移一级目录                       |
| `.`          | 把当前目录设为 cwd                 |
| `H` / `I`    | 切换隐藏文件 / 切换 gitignore 文件 |
| `Z`          | 折叠全部                           |
| `P`          | 预览面板开关                       |
| `<leader>/`  | 在当前目录内 grep                  |
| `<c-t>`      | 在当前目录开终端                   |
| `]g` / `[g`  | 跳到下 / 上一个 git 改动           |
| `]d` / `[d`  | 跳到下 / 上一个诊断                |
| `q` / `Esc`  | 关闭                               |

### 文件操作

| 键位      | 功能                                                 |
| --------- | ---------------------------------------------------- |
| `<Tab>`   | 多选（之后 `m`/`c`/`d` 作用于全部选中项）            |
| `m`       | 单选 = 重命名；多选 = 把选中项**移动**到当前目录     |
| `c`       | 单选 = 复制为…；多选 = 把选中项**复制**到当前目录    |
| `r`       | 重命名当前文件                                       |
| `a`       | 新建文件（以 `/` 结尾建目录，支持 `a/b/c.txt` 多级） |
| `d`       | 删除（优先丢进系统回收站）                           |
| `o`       | 用系统程序打开                                       |
| `u`       | 刷新                                                 |
| `y` / `p` | 复制路径到寄存器 / 粘贴（可跨目录、跨实例）          |

> 批量移动的姿势：源目录 `<Tab>` 选中多个文件 → 导航到目标目录 → `m`。
> 不再有独立的「Git 源 / 缓冲源」：Git 看 `<leader>ge`，buffer 看 `<leader>fb`。

---

## 搜索与跳转（snacks.picker）

### 打开 picker

| 键位         | 功能                                    |
| ------------ | --------------------------------------- |
| `<leader>ff` | 查找文件（尊重 .gitignore）             |
| `<leader>fg` | 全文搜索（ripgrep，实时）               |
| `<leader>fw` | 搜索光标下单词                          |
| `<leader>f/` | 当前文件内按行搜索                      |
| `<leader>fb` | 已打开 buffer                           |
| `<leader>fo` | 最近打开的文件                          |
| `<leader>fp` | 项目列表（选中后 cd 并恢复会话）        |
| `<leader>fd` | 诊断                                    |
| `<leader>fh` | Neovim 帮助文档                         |
| `<leader>fk` | 键位（忘记按键时用）                    |
| `<leader>fj` | 跳转历史（jumplist）                    |
| `<leader>fy` | 粘贴历史（yanky）                       |
| `<leader>fr` | **恢复上一次 picker**（连同输入和位置） |

另外，LSP 代码操作、粘贴历史等所有 `vim.ui.select` 选择菜单都统一用 picker 样式。

### picker 内键位

打开后光标在输入框（插入模式）里，直接打字即模糊过滤：

| 键位                                      | 功能                                  |
| ----------------------------------------- | ------------------------------------- |
| `<C-j>`/`<C-k>`、`<C-n>`/`<C-p>`、`↓`/`↑` | 列表下 / 上移                         |
| `<CR>`                                    | 打开                                  |
| `<C-v>` / `<C-s>` / `<C-t>`               | 垂直分屏 / 水平分屏 / 新标签打开      |
| `<Tab>` / `<S-Tab>`                       | 多选并下移 / 上移                     |
| `<C-a>`                                   | 全选                                  |
| `<C-q>`                                   | 把结果（或多选项）发送到 quickfix     |
| `<C-d>` / `<C-u>`                         | 列表翻半页                            |
| `<C-f>` / `<C-b>`                         | 预览窗口滚动                          |
| `<M-h>` / `<M-i>`                         | 切换显示隐藏文件 / gitignore 文件     |
| `<M-r>`                                   | grep 时切换正则 / 字面量              |
| `<C-g>`                                   | grep 时切换「实时搜索」与「过滤结果」 |
| `<M-p>`                                   | 开关预览                              |
| `<M-m>`                                   | 最大化 picker                         |
| `<C-Up>` / `<C-Down>`                     | 输入历史                              |
| `<C-r><C-w>`                              | 插入光标下单词                        |
| `<C-w>H/J/K/L`                            | 把 picker 挪到左 / 下 / 上 / 右       |
| `/`                                       | 在输入框与列表之间切换焦点            |
| `<Esc>` / `<C-c>`                         | 关闭                                  |
| `?`                                       | 显示全部键位                          |

**过滤语法**（输入框中）：

- 空格分隔多个词，结果需全部匹配：`nix module`
- `'foo` 精确匹配，`^foo` 开头匹配，`foo$` 结尾匹配，`!foo` 排除
- `<leader>fg` 里输入 `foo -- -g *.nix`，`--` 后面的参数直接交给 ripgrep

---

## 窗口内移动（flash）

| 键位            | 模式  | 功能                                              |
| --------------- | ----- | ------------------------------------------------- |
| `s`             | n/x/o | 输入 1~2 个字符，屏幕上出现标签，按标签字母跳过去 |
| `S`             | n/x/o | 按 treesitter 语法节点选择（函数、参数、代码块）  |
| `r`             | o     | 远程操作：`yr` + 跳转 + 动作，光标不动            |
| `/` `?` 搜索    | n     | 搜索时匹配处同样显示标签，可直接跳                |
| `f` `F` `t` `T` | n/x/o | 增强版：可重复按 `f` 跳下一个，并有高亮           |

例子：

- `s` `fu` → 屏幕上每个 `fu` 旁出现字母 → 按 `k` 跳到对应位置
- `dS` → 选择语法节点后删除整个函数
- `yr` → flash 跳到远处 → `iw` → 复制远处单词后光标回到原位

---

## 补全与 snippet

引擎是 **blink.cmp**（Rust 实现的模糊匹配）+ **LuaSnip**（friendly-snippets 提供
VSCode 风格片段）。

| 键位                | 功能                                            |
| ------------------- | ----------------------------------------------- |
| 正常打字            | 自动弹出补全菜单，200ms 后显示文档              |
| `<C-n>` / `<C-p>`   | 下 / 上一项                                     |
| `<Tab>` / `<S-Tab>` | 在 snippet 占位间前进 / 后退；否则选下 / 上一项 |
| `<CR>`              | 确认选中项（函数会自动补全括号）                |
| `<C-e>`             | 关闭菜单                                        |
| `<C-Space>`         | 手动呼出补全 / 文档                             |
| `<C-b>` / `<C-f>`   | 滚动文档窗口                                    |

- 灰色 **ghost text** 预览当前选中项。
- 输入函数参数时自动弹出**签名帮助**。
- 补全来源顺序：LSP → snippet → 路径 → 当前 buffer 单词。

---

## LSP：跳转、重构、诊断

所有 server 都已直接绑定 nixpkgs 包，不会在运行时下载。

### 跳转与信息

| 键位              | 功能                                       |
| ----------------- | ------------------------------------------ |
| `gd`              | 跳到定义                                   |
| `gD`              | 查找引用（注意：不是 Vim 原生的跳到声明）  |
| `gt`              | 跳到类型定义                               |
| `gi`              | 跳到实现                                   |
| `K`               | 悬浮文档（再按一次 `K` 进入浮窗，可滚动）  |
| `]]` / `[[`       | 在当前单词的所有引用间跳转（snacks.words） |
| `<C-o>` / `<C-i>` | 跳回 / 前进（跳转后返回原处）              |

光标停在某个符号上时，同名引用会自动高亮。

### 重构

| 键位         | 模式 | 功能                                      |
| ------------ | ---- | ----------------------------------------- |
| `<leader>cr` | n    | **重命名并实时预览**全部改动（推荐）      |
| `<leader>rn` | n    | 原生重命名（输入框）                      |
| `<leader>ca` | n/x  | 代码操作 / 快速修复（x 模式只作用于选区） |
| `<leader>cg` | n    | 为光标处函数 / 类生成文档注释（neogen）   |
| `<leader>cf` | n    | 格式化当前文件                            |

### 诊断

| 键位         | 功能                            |
| ------------ | ------------------------------- |
| `]d` / `[d`  | 下 / 上一个诊断                 |
| `gl`         | 浮窗显示本行完整诊断            |
| `<leader>xx` | 全部诊断面板（见 trouble 章节） |
| `<leader>xX` | 当前文件诊断面板                |
| `<leader>fd` | 用 picker 搜索诊断              |

显示方式：只有**光标所在行**展开多行诊断详情（lsp-lines），其他行只在行号旁
显示图标，避免满屏红字。

### Inlay hints 与 CodeLens

- **Inlay hints**：参数名、推导出的类型等以灰字内嵌在代码里，默认开启。
  rust-analyzer / gopls / ts_ls / lua_ls / clangd 已调好参数，`<leader>ih` 开关。
- **CodeLens**：函数上方的「运行测试 / N 个引用」等可执行提示，会自动刷新。
  `<leader>cl` 执行当前行的 codelens，`<leader>cL` 手动刷新。

---

## 格式化与 lint

**保存时自动格式化**（conform.nvim）：优先用下表的格式化工具，没有时回退到 LSP
格式化，超时 1 秒。手动格式化用 `<leader>cf`。

| 文件类型                    | 格式化工具               |
| --------------------------- | ------------------------ |
| Nix                         | nixfmt                   |
| Lua                         | stylua                   |
| Python                      | isort → black            |
| Rust                        | rustfmt（rustup 工具链） |
| Go                          | gofmt（go 工具链）       |
| JS/TS/JSON/YAML/MD/HTML/CSS | prettierd                |
| 其他所有                    | 删除行尾空格             |

**保存时 lint**（nvim-lint），结果会出现在诊断里：

| 文件类型     | linter                 |
| ------------ | ---------------------- |
| Python       | ruff                   |
| JS / TS      | eslint（eslint_d）     |
| 几乎所有文本 | typos（拼写，Hint 级） |

> 临时不想格式化：`:noautocmd w` 保存。

---

## 诊断与列表面板（trouble）

| 键位         | 功能                                 |
| ------------ | ------------------------------------ |
| `<leader>xx` | 项目诊断（底栏）                     |
| `<leader>xX` | 当前文件诊断                         |
| `<leader>xt` | TODO / FIXME / NOTE / HACK 列表      |
| `<leader>xs` | 符号大纲（右栏，不抢焦点）           |
| `<leader>cs` | 符号列表（获得焦点，可直接选择跳转） |

面板内键位：

| 键位                     | 功能                      |
| ------------------------ | ------------------------- |
| `<CR>` / 双击            | 跳转                      |
| `o`                      | 跳转并关闭面板            |
| `p` / `P`                | 预览一次 / 开关自动预览   |
| `<C-v>` / `<C-s>`        | 在垂直 / 水平分屏中打开   |
| `]]` / `[[` 或 `}` / `{` | 下 / 上一项               |
| `s`                      | 切换按严重度过滤          |
| `gb`                     | 切换「仅当前 buffer」过滤 |
| `zo`/`zc`/`za`/`zR`/`zM` | 折叠分组                  |
| `dd`                     | 从列表中删除该项          |
| `r` / `R`                | 刷新 / 开关自动刷新       |
| `q`                      | 关闭                      |
| `?`                      | 帮助                      |

TODO 注释会额外高亮，并在行号旁显示图标。支持的关键词有 `TODO:`、`FIXME:`、
`HACK:`、`WARN:`、`PERF:`、`NOTE:`、`TEST:`。

---

## Git

### 行内（gitsigns）

行号旁的色条标出新增 / 修改 / 删除的行。光标停 0.5 秒后，**行尾**会显示当前行的
blame（作者 · 时间 · 提交信息）。

| 键位         | 功能                      |
| ------------ | ------------------------- |
| `]h` / `[h`  | 下 / 上一个改动块（hunk） |
| `<leader>gp` | 浮窗预览当前 hunk 的 diff |
| `<leader>gs` | 暂存当前 hunk             |
| `<leader>gu` | 撤销上一次暂存            |
| `<leader>gS` | 暂存整个文件              |
| `<leader>gb` | 当前行完整 blame（浮窗）  |
| `<leader>gd` | 与暂存区对比（vimdiff）   |
| `<leader>gD` | 行内显示 / 隐藏已删除的行 |

### lazygit（完整 Git 界面）

| 键位         | 功能               |
| ------------ | ------------------ |
| `<leader>gg` | 浮窗打开 lazygit   |
| `<leader>gf` | 当前文件的提交历史 |
| `<leader>gL` | 仓库提交历史       |

- lazygit 配色会自动跟随 Dracula。
- 在 lazygit 里选中文件按 `e`，会**在当前 nvim 里**打开该文件（不会嵌套启动新实例）。
- lazygit 常用键：`<Space>` 暂存、`c` 提交、`P` 推送、`p` 拉取、`?` 帮助、`q` 退出。

### Git 状态文件列表

`<leader>ge` 用 picker 列出所有有改动的文件（替代原来的「文件树 Git 源」）：
回车打开、`<Tab>` 多选，暂存 / 提交交给 `<leader>gg`（lazygit）。

---

## Buffer、窗口与边栏布局

### Buffer（打开的文件）

顶部 **bufferline.nvim** 列出所有已打开的 buffer：带文件图标、诊断角标（⚠/󰀨）、
未保存的 ● 点；当前页签带紫色下划线高亮。鼠标可以点页签切换、悬停出现关闭按钮。

| 键位              | 功能                     |
| ----------------- | ------------------------ |
| `]b` / `[b`       | 下 / 上一个 buffer       |
| `]B` / `[B`       | 把当前页签右 / 左移一格  |
| `<leader>bp`      | 按字母快速跳转页签       |
| `<leader>bP`      | 固定 / 取消固定当前页签  |
| `<leader>fb`      | picker 选择 buffer       |
| `<leader>bd`      | 关闭当前 buffer          |
| `<leader>bo`      | 关闭其他所有 buffer      |
| `<leader>bl`      | 关闭右侧全部 buffer      |
| `<leader>bh`      | 关闭左侧全部 buffer      |
| `<C-^>`（normal） | 在最近两个 buffer 间切换 |

> 鼠标操作：左键点页签切换、中键 / 右键关闭、悬停 150ms 后出现关闭按钮。
> neo-tree / trouble / qf / dashboard 等面板不会进页签行。
>
> `<Tab>` **不**用来切 buffer：终端里 `<Tab>` 与 `<C-i>` 是同一个键码，
> 映射它会让 jumplist 前进失效。

### 窗口

| 键位                | 功能                                                          |
| ------------------- | ------------------------------------------------------------- |
| `<C-h/j/k/l>`       | 切到左 / 下 / 上 / 右窗口；**到边缘自动跳到 herdr 相邻 pane** |
| `<C-↑>` / `<C-↓>`   | 窗口加高 / 降低                                               |
| `<C-←>` / `<C-→>`   | 窗口收窄 / 加宽                                               |
| `<leader>Wv`        | 垂直分屏                                                      |
| `<leader>Ws`        | 水平分屏                                                      |
| `<leader>Ww`        | 所有窗口等分                                                  |
| `<leader>Wo`        | 只保留当前窗口                                                |
| `<leader>Wh` / `Wl` | 不换行时水平滚动                                              |
| `<leader>zm`        | 当前窗口临时全屏（再按恢复）                                  |
| `<leader>ue`        | 收起 / 展开所有钉住面板（右栏 + 底栏）                        |

`q` 可以直接关闭 quickfix、help、man、checkhealth 等特殊窗口。终端尺寸变化时，
窗口会自动重新等分。

---

## 终端

| 键位             | 模式        | 功能                                       |
| ---------------- | ----------- | ------------------------------------------ |
| `<C-/>`          | n / t       | 开关底部终端（高度 35%）                   |
| `2<C-/>`         | n           | 开关**第 2 个**独立终端（数字前缀 = 编号） |
| `<leader>tt`     | n           | 浮动终端（圆角）                           |
| `<leader>th`     | n           | 底部终端                                   |
| `<leader>tv`     | n           | 右侧纵向终端                               |
| 快速双击 `<Esc>` | t           | 退到 normal 模式（可滚动、复制输出）       |
| `q`              | n（终端内） | 隐藏终端（进程保留）                       |
| `i` / `a`        | n（终端内） | 回到终端输入                               |
| `<C-h/j/k/l>`    | t           | 直接跳到其他窗口                           |

- 单个 `<Esc>` 会**传给终端里的程序**（vim、fzf、htop 等不受影响），
  只有快速连按两次才退回 normal。
- 终端进程退出后，buffer 自动关闭。
- 进入终端窗口时自动进入插入模式。
- 部分终端模拟器把 `<C-/>` 发成 `<C-_>`，两者都已映射。

---

## 项目级搜索替换（grug-far）

| 键位         | 模式 | 功能                   |
| ------------ | ---- | ---------------------- |
| `<leader>sr` | n    | 打开搜索替换面板       |
| `<leader>sr` | x    | 用选中文本预填搜索框   |
| `<leader>sw` | n    | 用光标下单词预填搜索框 |

面板是一个可编辑的 buffer，顶部有几个输入框：**Search**、**Replace**、
**Files Filter**（如 `*.nix`）、**Flags**（ripgrep 参数，如 `-i`、`--hidden`）、
**Paths**。在框里正常编辑，结果会实时刷新。

| 键位（normal 模式） | 功能                                  |
| ------------------- | ------------------------------------- |
| `<Tab>` / `<S-Tab>` | 下 / 上一个输入框                     |
| `\r`                | **执行全部替换**                      |
| `\s`                | 把结果区的手动修改同步回文件          |
| `\l`                | 只同步当前行                          |
| `\f`                | 刷新                                  |
| `<CR>`              | 跳到结果所在位置                      |
| `<Down>` / `<Up>`   | 打开下 / 上一个结果位置               |
| `\i`                | 预览位置                              |
| `\q`                | 结果发送到 quickfix                   |
| `\e`                | 切换引擎（ripgrep ↔ ast-grep 结构化） |
| `\t` / `\a`         | 打开 / 添加搜索历史                   |
| `\c`                | 关闭                                  |
| `g?`                | 帮助                                  |

技巧：结果列表本身可以直接编辑，改完按 `\s` 就会逐行写回各文件，
相当于「在搜索结果里批量手改」。

---

## 代码折叠（nvim-ufo）

折叠范围由 LSP 提供，没有 LSP 时回退到缩进。打开文件时默认**全部展开**。

| 键位        | 功能                           |
| ----------- | ------------------------------ |
| `za`        | 切换当前折叠                   |
| `zc` / `zo` | 折叠 / 展开当前                |
| `zC` / `zO` | 递归折叠 / 展开                |
| `zR` / `zM` | 展开全部 / 折叠全部            |
| `zp`        | 浮窗**预览**折叠内容（不展开） |
| `zj` / `zk` | 跳到下 / 上一个折叠            |

折叠行末会显示被折叠的行数。也可以点击行号旁的折叠标记来开合。

---

## 调试（DAP）

基于 **nvim-dap + dap-ui + dap-virtual-text**：

| 语言           | 适配器               | 来源                      |
| -------------- | -------------------- | ------------------------- |
| Rust / C / C++ | codelldb（lldb-dap） | nixpkgs lldb              |
| Python         | debugpy              | nixvim 自动打包进 python3 |
| Go             | delve                | dev.go 模块提供           |

| 键位         | 功能                                |
| ------------ | ----------------------------------- |
| `<leader>db` | 切换断点                            |
| `<leader>dB` | 条件断点（输入表达式，如 `i > 10`） |
| `<leader>dc` | 开始 / 继续                         |
| `<leader>do` | 步过（F10）                         |
| `<leader>di` | 步入（F11）                         |
| `<leader>du` | 步出（Shift+F11）                   |
| `<leader>dt` | 终止                                |
| `<leader>dl` | 用上次配置重新运行                  |
| `<leader>dr` | 开关调试 REPL                       |
| `<leader>dU` | 手动开关 dap-ui                     |

调试流程：

1. 在目标行 `<leader>db` 下断点（行号旁出现标记）。
2. `<leader>dc` 开始调试。选择启动配置：
   - **Rust**：输入可执行文件路径，已预填 `target/debug/`（先 `cargo build`）。
   - **C/C++**：输入可执行文件路径（编译时带 `-g`）。
   - **Python**：选 "Launch file" 调试当前文件。
   - **Go**：选 "Debug" 调试当前包。
3. 会话开始后 **dap-ui 自动打开**：右栏是变量、调用栈、断点、监视，底栏是控制台。
   变量值同时以灰字显示在代码行尾（virtual text）。
4. 用 `<leader>do/di/du` 单步执行，`<leader>dc` 运行到下一个断点。
5. 程序结束或 `<leader>dt` 终止后，dap-ui 自动关闭。

dap-ui 面板内：`<CR>` 展开变量，`e` 编辑变量值，`d` 删除监视项；
在监视面板（watches）按 `i` 添加表达式。

---

## 启动页、项目与会话

### dashboard

不带文件运行 `nvim` 会进入启动页：

| 键  | 功能             |
| --- | ---------------- |
| `f` | 查找文件         |
| `n` | 新建文件         |
| `g` | 全文搜索         |
| `r` | 最近文件         |
| `s` | 恢复当前目录会话 |
| `q` | 退出             |

右栏列出**最近文件**和**最近项目**（按 git 根目录聚合）。选中项目后会 cd 到项目根，
并**自动恢复该项目的会话**；项目没有会话时会打开文件查找。

### 项目

`<leader>fp` 随时打开项目 picker，效果与 dashboard 选项目相同。项目来源有两个：
最近文件所在的 git 仓库，以及常用开发目录的扫描结果。

### 会话（persistence.nvim）

会话按**目录 + git 分支**分别保存：同一仓库的不同分支各有一套窗口布局。

| 键位         | 功能                         |
| ------------ | ---------------------------- |
| `<leader>qs` | 恢复当前目录（+分支）的会话  |
| `<leader>ql` | 恢复最近一次会话（不论目录） |
| `<leader>qd` | 本次退出**不**保存会话       |
| `<leader>qq` | 退出当前窗口                 |

- 退出 nvim 时自动保存，但至少要有 1 个文件 buffer 打开。
- 会话文件位于 `~/.local/state/nvim/sessions/`。

---

## 其他小工具

| 键位              | 功能                                                 |
| ----------------- | ---------------------------------------------------- |
| `<leader>.`       | 开关临时草稿 buffer（scratch，按文件类型持久保存）   |
| `<leader>S`       | 选择历史草稿                                         |
| `<leader>zz`      | 专注模式（zen：隐藏边栏 / 状态栏，内容居中）         |
| `<leader>zm`      | 当前窗口全屏（zoom）                                 |
| `<leader>n`       | 通知历史                                             |
| `\c`              | 开关顶部「上下文钉住」（treesitter-context）         |
| `<leader>ha`      | Harpoon：把当前文件加入钉板                          |
| `<leader>hh`      | Harpoon：打开钉板菜单（可编辑、调整顺序、`dd` 删除） |
| `<leader>h1`~`h4` | Harpoon：直接跳到第 1~4 个钉住的文件                 |

**Harpoon 用法**：把当前任务最常改的 3~4 个文件钉住，之后用 `<leader>h1`…`h4`
一键切换，比在 buffer 列表里找快得多。钉板按项目分别保存。

视觉增强（无需操作）：

- **dropbar**：窗口顶部显示面包屑 `路径 › 类 › 方法`，可以点击，下拉跳到同级符号。
- **treesitter-context**：在长函数里滚动时，函数签名会钉在窗口顶部。
- **snacks.indent**：缩进参考线，当前作用域高亮并带动画。
- **snacks.statuscolumn**：行号列整合 git 标记、诊断图标和折叠标记。
- **render-markdown**：Markdown 的标题、列表、表格、代码块直接在编辑区渲染。
- **colorizer**：`#ff79c6` 这类颜色值会以对应颜色作为背景显示。
- **rainbow-delimiters**：括号按嵌套层级着色，深嵌套时更容易定位。
- **平滑滚动**（snacks.scroll）：`<C-d>` / `<C-u>` / 滚轮 / `zz` 都是按行插值的短动画（120ms、约 40 帧、`outCubic`）；`<leader>uS` 可关掉，`<leader>uA` 关全部动画。
- **通知**：右上角弹出（snacks.notifier），LSP 进度单独在右下角显示（fidget）。

---

## Markdown 预览

两条轨道各管一段，互不替代：

| 轨道   | 插件                  | 管什么                                  | 键位         |
| ------ | --------------------- | --------------------------------------- | ------------ |
| 编辑时 | render-markdown       | 标题 / 列表 / 表格 / 代码块在编辑区渲染 | `<leader>mr` |
| 验收时 | markdown-preview.nvim | 浏览器里看真实排版、宽表、Mermaid、打印 | `<leader>mp` |

- 进入 `markdown` / `gitcommit` buffer 时自动开 `wrap` + `linebreak`，中文长段落不会在词中断行。
- `<leader>mr` 开关编辑器内渲染（`RenderMarkdown toggle`）：想看清原始 Markdown 源码时关掉它。
- `<leader>mp` 开关浏览器预览（`MarkdownPreviewToggle`）：在默认浏览器打开一个跟随 buffer 实时刷新的页面，滚动位置与编辑器同步。
- 预览样式来自 `modules/dev/nixvim/markdown-preview.css`，装到 `~/.config/markdown-preview/dracula.css`，配色与编辑器 Dracula 一致。

> 注意：`g:mkdp_markdown_css` 指向的文件会**整体替换**插件默认的 `/_static/markdown.css`，
> 不是追加。所以那份 CSS 必须自足（标题、列表、表格、代码块等基础排版都在里面）。

---

## 中文输入（rime）

编辑器内嵌 **rime.nvim**，默认读取 `~/.local/share/fcitx5/rime`，与系统 fcitx5
共用 CloudKeyTao 词库和配置。

| 键位（插入模式） | 功能        |
| ---------------- | ----------- |
| `<C-^>`          | 切换中 / 英 |
| `<C-@>`          | 启用 rime   |
| `<C-_>`          | 禁用 rime   |

- 好处：离开插入模式时自动回到英文，normal 模式的按键不会被输入法吃掉。
- 也可以完全不用 rime.nvim，直接用系统 fcitx5。两者**只开一个**即可，避免重复上屏。
- `rime.nix` 的 `postInstall` 会删掉 `$out/lua/vim`：那是 rime.nvim 从 xmake 包
  `packages/vim` 里带进来的 Neovim 标准库旧副本（`vim.uri`、`vim.fs`、`vim.iter`、
  `vim.json` …）。插件目录在 rtp 上排在 `$VIMRUNTIME` 之前，会直接遮蔽真正的运行时模块。
  它缺少 `vim.uri_from_bufnr`，曾导致每次 LSP 附加都报
  `attempt to call field 'uri_from_bufnr' (a nil value)`（E5108）。

---

## Neovide（GUI）

`neovide` 启动 GUI 版，读取同一份 nvim 配置。另外的 GUI 设置位于
`~/.config/neovide/config.toml`（由 `neovide.nix` 生成）：

- 字体：Maple Mono NF CN 14pt，CJK 回退到 Noto Sans Mono CJK SC
- 窗口 92% 不透明 + 背景模糊，圆角 12
- 光标动画 + 粒子特效（pixiedust），平滑滚动
- 浮窗圆角、阴影和模糊

> **`animated_windows` 已关闭**（`neovide.nix`）。edgy 排版右侧面板时会在几十毫秒内
> 多次改变窗口几何，终端里看不出来，但开启窗口动画后每一轮都会被当作一次 150ms
> 动画播放，面板会反复滑出滑入。如果面板抖动，先检查 `animated_windows` 是否被改动。

---

## 典型工作流

### 1. 开始一天的工作

```text
cd ~/Project/foo && nvim
→ dashboard 按 s 恢复会话（窗口、buffer、光标位置全部回来）
→ 或 <leader>fp 选别的项目
```

### 2. 阅读陌生代码

```text
<leader>ff 找入口文件 → <leader>xs 打开右栏大纲浏览结构
→ gd 跳定义，<C-o> 跳回 → gD 看谁调用了它
→ K 看文档，]] / [[ 在同一符号的引用间穿梭
→ zM 折叠全部看骨架，zp 预览某个折叠块
```

### 3. 重构

```text
<leader>cr 重命名符号（实时预览所有改动）
<leader>ca 代码操作（提取函数、自动导入、快速修复）
<leader>sr 项目级文本替换 → 检查结果 → \r 执行
保存即自动格式化 + lint，<leader>xx 检查有没有新问题
```

### 4. 修 bug

```text
<leader>xx 打开诊断面板 → 回车跳到问题处 → gl 看详情 → <leader>ca 修复
需要调试：<leader>db 下断点 → <leader>dc 启动 → <leader>do 单步
```

### 5. 提交代码

```text
]h / [h 逐个检查改动，<leader>gp 预览，<leader>gs 暂存
→ <leader>gg 打开 lazygit 写提交信息并推送
或用 <leader>ge 列出改动文件，<leader>gg 里 ga 暂存 / gc 提交
```

### 6. 跑命令

```text
<C-/> 底部终端 → 跑测试 → 双击 Esc 退回 normal 复制报错 → <C-/> 收起
同时需要第二个终端（如 dev server）：2<C-/>
```

---

## 语言支持矩阵

| 语言   | LSP           | 格式化      | lint                    | 调试     | 工具链来源（dev.\* 模块）      |
| ------ | ------------- | ----------- | ----------------------- | -------- | ------------------------------ |
| Nix    | nixd          | nixfmt      | —                       | —        | nixpkgs（Zed 用的 nil 也保留） |
| Lua    | lua_ls        | stylua      | —                       | —        | home 包                        |
| Python | pyright       | isort+black | ruff                    | debugpy  | python + uv + ruff             |
| Rust   | rust_analyzer | rustfmt     | clippy                  | codelldb | rustup                         |
| Go     | gopls         | gofmt       | staticcheck             | delve    | go + gopls                     |
| C/C++  | clangd        | —（LSP）    | clangd                  | codelldb | clang / llvm                   |
| JS/TS  | ts_ls         | prettierd   | eslint                  | —        | nodejs + pnpm / bun            |
| Java   | jdtls         | —（LSP）    | jdtls                   | —        | zulu17 + jdt-language-server   |
| Shell  | bashls        | —           | shellcheck（经 bashls） | —        | bash-language-server           |
| 文本   | typos_lsp     | —           | 拼写                    | —        | 上述所有文件类型               |

LSP server 补充说明：

- `lua_ls`：已把 `vim` 声明为全局变量，关闭第三方库检查和遥测。
- `pyright`：类型检查已关闭，只负责补全和跳转；lint 交给 ruff。
- `rust_analyzer`：保存时运行 `cargo clippy`。
- `gopls`：开启 staticcheck，补全会自动加 import。

---

## 配置结构与维护

```
modules/dev/nixvim/
├── home.nix       # 模块入口：rhen.nixvim.enable 开关 + 引入以下文件
├── options.nix    # rhen.nixvim.enable 选项声明
├── core.nix       # leader、vim 选项、autocmd（复制高亮 / 恢复光标 / 自动建目录 / q 关窗口）
├── ui.nix         # 交互层：跨层导航、<leader>u 开关面板、重载提示、gx
├── keymaps.nix    # 全局键位（唯一事实源）
├── plugins.nix    # UI / IDE 插件（snacks、edgy、blink、dap、ufo、harpoon…）
├── languages.nix  # treesitter、LSP、诊断、conform、lint、inlay hints、codelens
├── rime.nix       # rime.nvim（手写 derivation，升级时最容易坏）
└── neovide.nix    # Neovide GUI 设置
```

### 修改约定

- 所有插件都通过 nixvim 声明，包来自 nixpkgs，**不允许运行时下载**。
- 新增全局键位写进 `keymaps.nix`；插件内部键位写在对应插件的 settings 里。
- 新增 `<leader>` 前缀组时，同步在 `plugins.nix` 的 which-key `spec` 里加上组名。
- `lib.nixvim.mkRaw` 在模块作用域里不可用，Lua 代码统一写成 `{ __raw = "..."; }`。

### 文件浏览器与 edgy 的边界

- 文件浏览器是 **Snacks explorer**（picker 形态，浮层），不是钉住窗口，
  因此不再有「展开就折叠 / selector 认错窗口 / `q!` 退出 nvim」这些历史问题。
- edgy 只负责右侧（trouble symbols、dap-ui）与底部（终端、诊断、quickfix）。
  新增钉住视图时在 `plugins.nix` 的 edgy 配置里加，不要给 explorer 做钉住。
- 钉住面板的 `winfixwidth` 会禁止鼠标拖宽，用 `<C-w>>` / `<C-w><`。

### 构建与验证

```bash
nix build '.#homeConfigurations."rhencloud@nixos-desktop".activationPackage'
nix flake check --all-systems --option allow-import-from-derivation true
```

**无头 smoke test** 必须用 `-u` 显式指定 init.lua。nixvim 生成的是 wrapper 脚本，
本身不带 `-u`；在 fake HOME 下测试时如果不指定，nvim 会静默地以无配置状态运行，
测出的结果全是假象：

```bash
nix build '.#homeConfigurations."rhencloud@nixos-desktop".activationPackage' --out-link /tmp/hm-result
INITLUA=$(readlink -f /tmp/hm-result/home-files/.config/nvim/init.lua)
/tmp/hm-result/home-path/bin/nvim --headless -u "$INITLUA" \
  -c "lua print(vim.g.mapleader == ' ')" -c "qall!"
```

验证时要检查**配置确实生效**（比如 `Snacks.picker` / `require('edgy')` 的字段值、
`vim.fn.maparg()` 的结果），而不是只看「启动没报错」：很多插件的错误会被
`vim.schedule` 吞掉。生成的 init.lua 是 LuaJIT 字节码，
可以用 `nix run nixpkgs#luajit -- -bl <file>` 反汇编查看。

---

## 常见问题

**Q：文件浏览器怎么不是常驻左栏了？**
A：已从 neo-tree 换成 `Snacks.explorer()`（`<leader>e`）。它更轻、文件操作更强
（`<Tab>` 多选后 `m` 移动 / `c` 复制），代价是树变成浮层、需要时再开。
需要定位当前文件按 `<leader>fE`。

**Q：Git 改动在哪儿看？**
A：`<leader>ge` 列出改动文件（picker），`<leader>gg` 是 lazygit，`]h` / `[h` 逐个 hunk。

**Q：`<leader>bb` 怎么没了？**
A：它和 `<leader>fb` 重复，已删；buffer 统一用 `<leader>fb`。

**Q：`s` 按下去怎么不是删字符替换了？**
A：`s` 被 flash 跳转占用（原生 `s` 等价于 `cl`，直接用 `cl` 即可）。
包围操作在 `gs` 前缀下：`gsa` / `gsd` / `gsr`。

**Q：`<Tab>` 怎么不切 buffer 了？**
A：`<Tab>` 和 `<C-i>` 在终端里是同一个键码，映射它会让 jumplist 前进永久失效。
改用 `]b` / `[b`。补全菜单里的 Tab 行为不受影响。

**Q：为什么保存有 `<C-s>` 和 `<leader>w` 两个键？**
A：`<C-s>` 照顾 IDE 肌肉记忆（三种模式都能用），`<leader>w` 照顾 Vim 习惯。
注意窗口操作在 `<leader>W`（大写），`<leader>q` 是会话前缀，退出是 `<leader>qq`。

**Q：终端里按 Esc 没反应？**
A：单个 Esc 会传给终端里的程序（这样 vim / fzf 才能正常使用）。要退回 normal 模式，
请**快速连按两次** Esc。

**Q：`<leader>rn` 和 `<leader>cr` 有什么区别？**
A：`<leader>rn` 是原生输入框；`<leader>cr`（inc-rename）在输入新名字时**实时预览**
所有会被改动的位置，推荐用后者。

**Q：打开文件时代码全被折叠了？**
A：不应该发生。`foldlevel` 已设为 99（默认全部展开）。如果仍然出现，先 `zR` 全部展开，
再检查是否被会话恢复了折叠状态。

**Q：边栏窗口拖不动？**
A：edgy 的已知限制。用 `<C-w>>` / `<C-w><` 调宽，`<C-w>+` / `<C-w>-` 调高，
`<C-w>=` 恢复默认。

**Q：Java 的 jdtls 起不来，报找不到 JAVA_HOME？**
A：dev.java 设置了 `JAVA_HOME=zulu17`。如果启动 nvim 的 shell 还没加载这个环境变量，
重新登录 shell 后再试。

**Q：编辑器里英文正常，中文不上屏？**
A：先按 `<C-^>` 切换 rime；仍然不行就在系统层切换 fcitx5。rime.nvim 和 fcitx5
只需开一个。

**Q：打开文件报 `attempt to call field 'uri_from_bufnr' (a nil value)`（E5108）？**
A：插件目录在 rtp 上抢了 `lua/vim/*`，用旧副本遮蔽了 Neovim 自带的标准库模块。
目前已知臂手是 `rime.nvim` 带进来的 `packages/vim`，`rime.nix` 已在安装后删除
`$out/lua/vim`。自己添加插件时不要让它产出 `lua/vim/` 下任何文件。

**Q：升级 nixpkgs / nixvim 后 nvim 挂了？**
A：按脆弱程度依次排查：

1. `rime.nix`（手写 xmake derivation，头号嫌疑）
2. DAP 适配器（lldb 的 `lldb-dap` 可执行文件名偶尔会变）
3. 插件 API 变动（blink 配置、ufo provider、harpoon2 的 `settings.settings` 层级）

可以先注释掉对应模块，确认能构建后再逐个恢复。

**Q：想临时用一个不带插件的 nvim？**
A：`nvim --clean`。
