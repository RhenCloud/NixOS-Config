# 工作流使用手册：kitty + herdr + pi + nvim + elio

这份文档讲**怎么用**。设计取舍、为什么不用某个插件，见
`~/.agents/workflows/kitty-herdr-pi-nvim-elio.md` 与 `plugin-recommendations.md`；
nvim 的完整键位与插件细节见 [`docs/nixvim.md`](./nixvim.md)。

一句话：**一个 kitty 窗口里，herdr 切空间，pane 分角色，elio 找文件，nvim 改代码，
pi 干活。**

---

## 目录

1. [30 秒心智模型](#30-秒心智模型)
2. [第一次上手（10 分钟）](#第一次上手10-分钟)
3. [每天的动作](#每天的动作)
4. [键位速查](#键位速查)
5. [组件详解](#组件详解)
6. [场景配方](#场景配方)
7. [worktree 规则与反模式](#worktree-规则与反模式)
8. [故障排查](#故障排查)
9. [维护与扩展](#维护与扩展)
10. [一页速查卡](#一页速查卡)

---

## 30 秒心智模型

只有三层，记住它就不会迷路：

```text
kitty 窗口
└─ herdr session
   ├─ workspace  = 一个 git checkout（= 一个 worktree）   ← 用 alt+j / alt+k 切
   │  ├─ tab     = 同一 checkout 里的一个任务/视角        ← 用 alt+h / alt+l 切
   │  │  ├─ pane = 一个角色：pi / nvim / elio / shell     ← 用 prefix+h/j/k/l 切
```

三条硬规则：

| 规则 | 含义 |
| --- | --- |
| **workspace = worktree** | 并行干活 = 多个 workspace，不是多个 tab |
| **tab = 同一目录的视角** | 同 workspace 的 tab 共享同一份文件，不能用来隔离并行改动 |
| **pane = 角色** | 一个 tab 里放 pi + nvim + elio，互相投递文件/命令 |

角色分工：

| 角色 | 工具 | 只干这件事 |
| --- | --- | --- |
| 空间 | herdr | workspace / tab / pane / agent / worktree |
| 找文件 | elio（`e`） | 跨目录浏览、预览、批量操作、退出时 cd |
| 改代码 | nvim（`v`/`edit`） | LSP、补全、搜索、诊断、diff |
| 干活 | pi | 写代码、跑命令、审查、查资料 |
| 轻编辑 | TTT | 秒开看大文件、改 md/json |

---

## 第一次上手（10 分钟）

### 1. 打开 kitty，进入 herdr

```bash
herdr            # 已开过就直接 attach 回上次的会话
```

第一次会问是否关闭 onboarding，配置里已经是 `onboarding = false`，直接可用。

### 2. 建一个项目工作区

按 `prefix+p`（`alt+space` 然后 `p`）打开 **herdr-plus projects**，选一个已有项目模板
（`main` / `nextbridge` / `TransSearch` / `voidswitch`）。

模板会自动建好 tab：`pi` / `edit` / `dev` / `elio`。没有你的项目就先手工：

```bash
# 在 herdr 的 shell pane 里
cd ~/Project/Foo
```

然后 `prefix+shift+g`（worktrunk）可以基于分支建 worktree workspace。

### 3. 认识当前布局

```text
┌─────────────┬─────────────┐
│ pi          │ nvim        │   pane 1: 让 agent 干活
│ (agent)     │ (edit)      │   pane 2: 你看代码
├─────────────┴─────────────┤
│ shell / elio              │   pane 3: 跑命令、找文件
└───────────────────────────┘
```

### 4. 打开编辑器

在任何 pane 里：

```bash
v            # = edit，本 workspace 共享的 nvim
v src/x.nix  # 直接把文件投递到同一个 nvim
```

`v` / `vi` / `vim` 都是 `edit` 的别名。**同一个 workspace 内只有一个 nvim**，
不同 worktree 各自一个，LSP 根目录不会串。

### 5. 找文件并打开

```bash
e            # elio，退出时 shell 跟着 cd 到你最后所在的目录
```

在 elio 里回车打开文本文件 → 自动进入本 workspace 的 nvim（不是新开一个）。
`ctrl+shift+e` 会在右侧新 pane 开一个 elio。

### 6. 让 pi 干活

在 `pi` pane 里直接说人话：

```text
把 modules/dev/nixvim/ui.nix 里的 toggle 补上 <leader>ub
```

pi 改完文件，你的 nvim 会**自动重载**并弹一条「已重载（外部修改）：xxx」。

### 7. 记住这 8 个键就够了

| 键 | 作用 |
| --- | --- |
| `alt+space` | herdr prefix（所有 herdr 组合键的前缀） |
| `alt+h` / `alt+l` | 上一个 / 下一个 tab |
| `alt+j` / `alt+k` | 下一个 / 上一个 workspace |
| `prefix+h/j/k/l` | 切 pane |
| `prefix+p` | 项目选择 |
| `prefix+r` | 代码审查（reviewr）开关 |
| `ctrl+shift+e` | 右侧开 elio |
| `v` / `e` | 编辑器 / 文件管理器 |

> 忘了键位？shell 里跑 `hkeys`；nvim 里按 `<leader>` 停一下看 which-key，
> 或 `<leader>fk` 搜全部键位。

---

## 每天的动作

### 进入某个项目

```bash
herdr                        # attach
alt+j / alt+k                # 在 workspace 间切换
alt+h / alt+l                # 在 tab 间切换
prefix+p                     # 或者用 projects 菜单重新打开
```

### 一个任务的标准姿势

1. `prefix+shift+v` → `vibe`：基于 `main` 建 `rhencloud/<分支名>` 的 worktree
   workspace，自动左 pi、右 edit。
2. 在左边告诉 pi 要做什么；右边用 `v` 看它改了什么。
3. `prefix+r` 用 reviewr 过一遍 diff。
4. `prefix+shift+m` 合并（squash）或 `prefix+shift+n`（保留每个提交）。
5. `prefix+shift+d` 删掉 worktree。

### 只改一点东西

不需要 worktree：直接在当前 workspace 的 `edit` pane 里改，改完
`<leader>gg`（lazygit）提交，或让 pi 帮你写 commit message。

### 找文件 / 看图片 / 批量重命名

用 elio（`e`）。它适合**跨目录**；项目内找文件更快的是 nvim 的
`<leader>ff`（文件名）/ `<leader>fg`（全文）。

---

## 键位速查

分层原则：**herdr 用 `alt+` 直键，内层程序用 `ctrl+shift+` 或 `<leader>`**，互不重叠。

### kitty

| 键 | 作用 |
| --- | --- |
| `ctrl+shift+e` | 已解绑（`no_op`），透传给 herdr 开 elio |
| `ctrl+v` | 粘贴（裸 kitty shell 里也能用） |
| 其余 `ctrl+shift+*` | kitty 默认（新窗口、关标签、翻页…） |

kitty 只解绑了真正冲突的键，别的大面积默认键都保留。

### herdr

| 键 | 作用 |
| --- | --- |
| `alt+space` | prefix |
| `alt+h` / `alt+l` | 上一个 / 下一个 tab |
| `alt+k` / `alt+j` | 上一个 / 下一个 workspace |
| `alt+i` / `alt+o` | 上一个 / 下一个 agent |
| `prefix+h/j/k/l` | pane 焦点 |
| `prefix+p` | herdr-plus projects |
| `prefix+down` | herdr-plus quick actions |
| `prefix+r` | reviewr 开关 |
| `prefix+shift+v` | `vibe`：新建并行 worktree（pi + edit） |
| `prefix+shift+g` | worktree 切换/创建（基于默认分支） |
| `prefix+shift+c` | worktree 切换/创建（基于当前分支） |
| `prefix+shift+r` | worktree 切换/创建（本地或远程分支） |
| `prefix+shift+m` | 合并到目标分支（squash） |
| `prefix+shift+n` | 合并（保留每个提交） |
| `prefix+shift+d` | 删除 worktree |
| `ctrl+shift+e` | 右侧 pane 开 elio |

### nvim（只列工作流相关的）

完整键位见 `docs/nixvim.md`，或 `<leader>fk`。

| 键 | 作用 |
| --- | --- |
| `<C-h/j/k/l>` | 窗口间移动；**走到边缘会自动跳到 herdr 相邻 pane** |
| `<leader>e` | 文件树（Snacks explorer） |
| `<leader>ff` / `<leader>fg` | 找文件 / 全文搜索 |
| `<leader>fb` | buffer 列表 |
| `<leader>fE` | 在文件树里定位当前文件 |
| `<leader>fc` | 命令面板 |
| `<leader>ge` / `<leader>gg` | git status / lazygit |
| `<leader>tt` / `<leader>th` / `<leader>tv` | 终端（底部 / 水平 / 垂直） |
| `<leader>zp` | 折叠预览（ufo peek） |
| `<leader>u…` | UI 开关面板，见下 |
| `gx` | 用系统程序打开光标下的链接/路径 |

**`<leader>u` 开关面板**（状态会显示在 which-key 里）：

| 键 | 开关 | 键 | 开关 |
| --- | --- | --- | --- |
| `uw` | 自动换行 | `ud` | 诊断 |
| `ul` | 不可见字符 | `ui` | Inlay Hints |
| `us` | 拼写检查 | `uI` | 缩进线 |
| `uc` | 当前行高亮 | `uW` | 引用高亮 |
| `uf` | 代码折叠 | `uT` | Treesitter 高亮 |
| `un` | 行号 | `uS` | 平滑滚动 |
| `uz` | 专注模式 | `uZ` | 窗口放大 |
| `uA` | 动画 | `uC` | 上下文头 |

### elio

| 键 | 作用 |
| --- | --- |
| `Enter` | 打开（文本/代码 → 本 workspace 的 nvim） |
| `?` | 内置键位帮助 |
| `P` | 跳到 `~/Project` |
| `D` / `T` | 跳到下载 / `/tmp` |
| `r` | 跳到当前 git 仓库根 |
| `q` | 退出；**shell 会 cd 到你退出时所在目录** |

### pi

| 操作 | 作用 |
| --- | --- |
| 直接输入 | 提问 / 派活 |
| `Ctrl+P` | 在配置的模型间循环 |
| `/model` | 换模型 |
| `/help` | 命令列表 |
| `pi -c` | 继续当前目录最近一次会话 |
| `pi -r` | 选择历史会话恢复 |
| `pi -p "…"` | 一次性执行，不进交互 |

---

## 组件详解

### kitty

- 唯一窗口；主题跟随 noctalia 生成的配色（`include themes/noctalia.conf`）。
- 只改了两个键：`ctrl+shift+e` 透传给 herdr，`ctrl+v` 粘贴。
- 图形/IME 都开着（`wayland_enable_ime = yes`），herdr 的 `kitty_graphics` 可用。

### herdr

**是什么**：终端工作区管理器（workspace / tab / pane / agent / worktree），
服务端常驻，关掉 kitty 再 attach 回来东西还在。

**常用 CLI**（脚本和排查都用得上）：

```bash
herdr status                     # 客户端/服务端状态
herdr workspace list             # 所有 workspace
herdr tab list                   # 所有 tab
herdr pane list                  # 所有 pane
herdr worktree list              # worktree 形态的 workspace（含 is_prunable）
herdr worktree create --cwd . --branch feat/x --base main --label Foo@feat/x --focus
herdr worktree remove <name>
herdr server reload-config       # 改完 config.toml 后热重载键位
```

**agent 与 pane**：pi 在 herdr 眼里是 agent，`alt+i` / `alt+o` 在 agent 间跳，
`prefix+down` 的 quick actions 可以直接给 agent 发指令。

**projects 模板**：`~/.config/herdr/plugins/config/cloudmanic.herdr-plus/projects/*.toml`
声明「长期常驻」的项目布局（`working_dir` + 多个 `[[tabs]]`，tab 可以再拆
`[[tabs.panes]]`）。并行分支**不要**写进模板，用 worktree。

### edit

```bash
edit [文件...]      # = v / vi / vim
```

行为：

| 场景 | 结果 |
| --- | --- |
| 不在 herdr 里 | 直接 `exec nvim` |
| herdr 内，本 workspace 已有 nvim | 把文件投递过去（`--remote-silent`），立即返回 |
| herdr 内，本 workspace 还没有 nvim | 冷启动一个 `--listen` server，本 pane 成为编辑 pane |

socket 位置：

```bash
ls "$XDG_RUNTIME_DIR"/nvim-herdr-*.sock     # 每个 workspace 一个
```

所以：

- 同 workspace 任意 tab/pane 的 `edit` 都进**同一个** nvim；
- 不同 worktree 是**不同** nvim，LSP 根目录天然隔离；
- 关掉 workspace 不会自动杀 nvim，socket 残留会被下次冷启动自动清理。

### nvim

完整手册：[`docs/nixvim.md`](./nixvim.md)。工作流层面只需要知道：

- **跨层导航**：`<C-h/j/k/l>` 在本层窗口间移动，走到边缘就调
  `herdr pane focus`，光标直接进相邻 pane。不在 herdr 里时自动退化为普通 `wincmd`。
- **自动跟随外部改动**：`autoread` + `checktime`，pi 或 git 改了文件会自动重载，
  并在右下角提示「已重载（外部修改）：文件名」。
- **文件树是 Snacks explorer**（`<leader>e`），不再是 neo-tree；树里 `Tab` 多选、
  `m` 移动、`c` 复制、`d` 删除。
- **唯一的 picker 是 Snacks.picker**，没有第二套。

### elio

```bash
e            # = elio
e ~/Project  # 指定起点
```

- 文本/代码/配置：`edit`（终端 nvim，本 workspace 共享）
- 图片：gwenview
- 其他类型：系统 mimeapps 默认
- 退出时 shell `cd` 到最后的目录（fish 函数包装，等价于 `elio shell install`）
- `ctrl+shift+e`：右侧新 pane 开 elio（`elio-pane`）
- 也可作为 XDG 文件选择器（portal 已启用）

**边界**：elio 不做代码编辑，项目内找文件用 nvim 的 picker 更快。

### pi

```bash
pi                 # 新会话
pi -c              # 继续当前目录最近会话
pi -r              # 挑一个会话恢复
pi -p "解释这个报错" # 一次性
pi --model 'voidswitch/deepseek-v4.1-flash' --thinking high
```

- 模型/provider 在 `~/.pi/agent/models.json`（sops 渲染），`Ctrl+P` 循环。
- 系统提示追加在 `~/.pi/agent/APPEND_SYSTEM.md`。
- 会话按目录保存：同一 worktree 里 `pi -c` 接得上，不同 worktree 互不干扰。
- pi 是**独立 pane**，不要嵌进 nvim：这样它有自己的 cwd、生命周期和 worktree 边界。

### TTT

独立的轻量编辑器（`ttt`，或应用菜单里打开）。

- 适合：秒开看几千行日志/JSON、改一个 md、临时笔记。
- 不适合：需要 LSP、重构、多文件导航的项目开发 → 用 nvim。
- 主题 dracula、formatOnSave、行号等已在 `modules/_common/ttt/home.nix` 配好。

---

## 场景配方

### A. 单项目日常开发（不需要隔离）

```text
workspace Foo (main)
├─ tab: edit ── nvim（改代码）
├─ tab: pi   ── 让 agent 改另一块
└─ tab: shell── 跑测试
```

1. `prefix+p` 打开项目模板。
2. `v` 进 nvim，`<leader>ff` 找文件。
3. 测试在 shell tab 跑；失败贴给 pi。
4. `<leader>gg` lazygit 提交。

### B. 并行 vibe coding（推荐主线）

```bash
# 方式一：一键
prefix+shift+v            # 输入分支名，例如 auth
# → 建 rhencloud/auth worktree，左 pi / 右 edit

# 方式二：worktrunk 菜单
prefix+shift+g            # 选分支或新建
```

每个 worktree workspace 里：

- **一个 agent**，cwd 就是该 checkout；
- 一个 `edit`（该 workspace 独占的 nvim）；
- 需要时 `ctrl+shift+e` 开 elio。

`alt+j/k` 在几个分支之间跳，互不影响。

### C. 代码审查

1. `prefix+r` 打开 reviewr，看本 workspace 的 diff。
2. 需要深挖时在 nvim 里 `<leader>ge`（git status）或 `:Gvdiffsplit`。
3. 把可疑点丢给 pi：「review 这个 diff，只报问题不要改」。
4. 审完再让**一个** agent 统一修，避免多个 agent 抢同一批文件。

### D. 跨仓库找东西

```bash
e ~/Project      # 从一个入口浏览所有项目
```

- 找到文件回车 → 进**当前 workspace** 的 nvim（注意：投递目标是当前 workspace，
  不是文件所属项目）。要进另一个项目的 nvim，先 `alt+j/k` 切到那个 workspace。
- 只是想看内容：用 elio 的预览，或 `ttt 文件`。

### E. 远程机器

```bash
herdr --remote <ssh-target>      # 远端 herdr 会话
```

本地键位不变，workspace/pane 都在远端。适合服务器上跑长任务、看日志。

### F. 临时实验，不想污染仓库

```bash
prefix+shift+v  → 分支名 tmp
```

实验完 `prefix+shift+d` 删 worktree；不满意就直接丢，不动 main。

---

## worktree 规则与反模式

#### 正确

- 并行 = 多 worktree = 多 workspace，一个 agent 一个 checkout。
- tab label 用任务/分支名（`auth`、`ui`），不要重复项目名。
- 合并前先 `prefix+r` 看 diff。
- 定期 `herdr worktree list`，`is_prunable` 的清掉。

#### 错误

| ❌ 做法 | 后果 |
| --- | --- |
| 一个 workspace 多个 tab 跑多个 agent 改同一目录 | 同 checkout 冲突，改动互相覆盖 |
| 把 worktree 当 tab 用 | herdr 的 worktree 是 workspace 级，层级不对 |
| 每个文件都冷启动 nvim | 用 `edit` 投递，别绕开它 |
| `$EDITOR` 指成 shell 函数 | elio 只 exec PATH 可执行文件 |
| 在 nvim 里内嵌 pi | 失去 pane/agent 生命周期与 worktree 隔离 |
| tab 全叫项目名 | `alt+h/l` 里分不清任务 |
| 大面积改 kitty 默认键 | 只解绑真正冲突的键 |
| 留一堆失效 worktree | 磁盘和 `worktree list` 都变脏 |

---

## 故障排查

### nvim 没跟着文件走 / 打开的是另一个 nvim

```bash
echo $HERDR_WORKSPACE_ID          # 必须有值
ls "$XDG_RUNTIME_DIR"/nvim-herdr-*.sock
```

- socket 不在 → 你不在 herdr 里，或该 workspace 还没冷启动过。
- socket 在但连不上 → 残留，`rm` 掉再 `v`。
- 想确认某个 nvim 属于谁：`nvim --server <sock> --remote-expr 'expand("%:p")'`。

### 改了 herdr 键位没生效

```bash
herdr server reload-config
```

`config.toml` 由 Home Manager 生成，改仓库后要 `nix run .#switch -- nixos-desktop`。

### 键位被内层程序吃掉

- `ctrl+shift+e`：kitty 已 `no_op`，若仍无效检查是否在别的终端里。
- `ctrl+h/j/k/l` 这类：herdr 已刻意不直绑，避免吞 TTT/shell 的键。
- nvim 的 `<C-h/j/k/l>` 在边缘会转给 herdr；不在 herdr 里就只是普通窗口移动。

### elio 打开文本进了奇怪的编辑器

`open.rules` 已写死 `edit`，不再依赖 `$EDITOR`。若仍异常：

```bash
which edit          # 必须存在（dev 角色才装）
echo $EDITOR        # 仅作参考，elio 不再使用
```

### 新装的命令找不到 / PATH 是旧的

herdr server 是长期进程，环境变量是启动时的快照。重开 server：

```bash
herdr server stop && herdr
```

### nvim 提示「已重载（外部修改）」

正常行为：pi/git 改了磁盘文件，nvim 自动重载并提示。想手动确认用 `:checktime`。

### 插件/配置没生效

```bash
nix run .#test -- nixos-desktop      # 临时激活试配置
nix run .#switch -- nixos-desktop    # 正式切换
```

nvim 里 `:messages` 看启动报错；`:Lazy` 不适用（nixvim 声明式管理，没有 lazy.nvim）。

### 想知道当前到底有哪些键

```bash
hkeys                # 工作流速查
```

nvim：`<leader>` 停顿、`<leader>fk`。

---

## 维护与扩展

### 配置在哪

| 东西 | 位置 |
| --- | --- |
| herdr 键位/行为 | `modules/_common/herdr/herdr/config.toml` |
| herdr 布局声明 | `modules/_common/herdr/herdr/layout.nix` |
| herdr 插件列表 | `modules/_common/herdr/plugins/mod.nix` |
| 项目模板 | `modules/_common/herdr/plugins/herdr-plus/projects/*.toml` |
| `edit` / `vibe` / `elio-pane` / `hkeys` | `packages/edit`、`packages/herdr-helpers` |
| elio | `modules/_common/elio/home.nix` |
| fish 别名 | `modules/_common/fish/home.nix` |
| nvim | `modules/dev/nixvim/`（`ui.nix` 是交互层） |
| pi | `modules/dev/pi/home.nix` |

### 加一个项目模板

新建 `modules/_common/herdr/plugins/herdr-plus/projects/Foo.toml`：

```toml
name = "foo"
description = "Foo 项目"
group = "RhenCloud"
working_dir = "~/Project/Foo"

[[tabs]]
name = "pi"
command = "pi"

[[tabs]]
name = "edit"
command = "edit"

[[tabs]]
name = "elio"
command = "elio"
```

切换后 `prefix+p` 就能看到。

### 改键位

1. herdr 的键写 `config.toml` 的 `[keys]` 或 `[[keys.command]]`；
2. 内层程序（nvim / elio / kitty）各自配置；
3. 原则：**herdr 用 `alt+`，内层用 `ctrl+shift+` 或 `<leader>`**，不要抢同一组合；
4. `herdr server reload-config` 或重新 switch。

### 更新

```bash
nix flake update
nix run .#switch -- nixos-desktop
herdr update            # herdr 自身（独立于 nix）
```

### 验证工作流没坏

```bash
nix build .#homeConfigurations."rhencloud@nixos-desktop".activationPackage
nix run .#test -- nixos-desktop
```

手工 checklist：

- [ ] `v` 在 herdr 里能投递到已有 nvim
- [ ] `e` 退出后 shell 的 cwd 变了
- [ ] `ctrl+shift+e` 右侧出 elio
- [ ] `<C-l>` 从 nvim 最右窗口跳到 herdr 右侧 pane
- [ ] `prefix+shift+v` 能建 worktree 并自动布局
- [ ] pi 改文件后 nvim 弹重载提示

---

## 一页速查卡

```text
空间
  alt+space            prefix
  alt+h / alt+l        tab  ← →
  alt+j / alt+k        workspace（项目/分支）→ ←
  alt+i / alt+o        agent
  prefix+h/j/k/l       切 pane

项目与并行
  prefix+p             projects 菜单
  prefix+shift+v       vibe：新 worktree（pi + edit）
  prefix+shift+g/c/r   worktree 切换/创建（默认/当前/远程）
  prefix+shift+m/n     合并（squash / 保留提交）
  prefix+shift+d       删除 worktree

编辑与浏览
  v / vi / vim         edit（workspace 共享 nvim）
  e                    elio（退出 cd）
  ctrl+shift+e         右侧开 elio
  prefix+r             reviewr

nvim
  <C-h/j/k/l>          窗口移动，边缘转 herdr
  <leader>e            文件树
  <leader>ff / fg      找文件 / 全文
  <leader>fb           buffer
  <leader>fc           命令面板
  <leader>ge / gg      git status / lazygit
  <leader>tt           终端
  <leader>u…           UI 开关
  gx                   系统打开链接

排查
  hkeys               键位速查
  herdr status
  herdr server reload-config
  herdr server stop && herdr    刷新环境变量
```
