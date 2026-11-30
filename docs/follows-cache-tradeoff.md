# follows vs 外部缓存命中：架构权衡分析

> 状态：分析报告（2026-11-28），未实施。决策权在仓库所有者。

## 背景

仓库惯例是所有 flake input 都声明 `inputs.nixpkgs.follows = "nixpkgs"`，
让每个 input 的构建都基于**本仓库 pin 的同一份 nixpkgs**。好处是依赖
树统一、磁盘闭包小、不会出现同库多版本并存。

代价：**外部二进制缓存全部失效**。上游项目（hyprland、vicinae 等）用
它们自己 pin 的 nixpkgs 构建并推送 cachix，drv hash 天然与我们 follows
重组后的 hash 不同。实测（publish-cache round-4）：桌面组 5860 条
copying 全部来自 cache.nixos.org，外部 cachix 贡献为零。

## 实测数据（2026-11-28）

对每个候选 input，按"解除 follows 后"的上游原始构建求值 outPath 并查
对应 cachix narinfo：

| input | 上游缓存 | narinfo 命中 | 编译规模 | 解除收益 |
|---|---|---|---|---|
| vicinae | vicinae.cachix.org | ✅ 200 | Qt/C++ 大应用（~15min+） | 高 |
| hyprland | hyprland.cachix.org | ✅ 200 | 大 C++ 桌面栈（~30min+） | 高 |
| noctalia | noctalia.cachix.org | ❌ 空缓存 | 973 步 QML/C++ | **零**（上游 CI 用 ccache，不发二进制） |
| niri | niri.cachix.org | ❌ 无意义 | Rust | **零**（我们打了 pin.patch，必然重编） |
| caelestia | 无独立缓存 | — | QML 壳 | 低（主要靠 nix-community 散装命中） |
| aagl | 无可靠缓存 | — | 游戏组件 | 低 |
| zen-browser | 官方 flake 自带缓存 | 待测 | 二进制重打包 | 中（本身是二进制分发） |

## 成本

解除某个 input 的 follows 会引入**第二份 nixpkgs 闭包**：

1. **磁盘**：该 input 独有的依赖按它 pin 的 nixpkgs 再实例化一份。
   hyprland 栈约 2-4 GB 额外 store 占用（与共享部分的去重相抵）。
2. **求值内存/时间**：每多一份独立 nixpkgs，`nix eval` 的实例化成本
   显著上升（单份完整求值本身就以分钟计）。
3. **版本错配风险**：WM/桌面组件与本仓库系统的 mesa/wayland 版本分离，
   虽 Nix 引用正确性保证运行不出错，但图形栈组件版本差可能带来
   行为差异（驱动接口、协议版本），属于**正确性无虞、体验有变量**。
4. **CI 缓存红利衰减**：hot cache 起来后，即使不解绑，重型包已被
   heavy-base 机制覆盖——解除 follows 的边际收益**只剩首轮冷启动**。

## 结论与建议

**不建议批量解除 follows**。理由：

1. round-8 证明 heavy-base + attic 已把 desktop 压到 9 分钟，重型包
   的编译问题在自有缓存体系内已解决。
2. 解除 follows 省的是"缓存冷启动那一次"的编译；日常命中 attic 后
   两者无差别。为低频场景引入永久的双 nixpkgs 闭包不划算。
3. 磁盘与体验一致性代价是持续付出的。

**可以考虑的例外**（按价值排序）：

- **vicinae**：它是独立 Qt 应用，与系统图形栈耦合弱，版本错配风险最小；
  上游 cachix 命中已实测。如果在 CI 冷启动场景频繁（比如 auto-update
  每 12h 撞新 rev），值得单独评估。
- **zen-browser**：本身就是二进制重打包，follows 与否几乎不影响什么
  （不解包重编译），意义不大——但反过来解绑也无成本，随意。

**明确不值得动的**：hyprland（图形栈耦合深、双闭包最大）、noctalia
（上游缓存是空的，解了也没用）、niri（patch 决定必须自编译）。

## 如果决定实施 vicinae 解绑

改动极小——`flake.nix` 删掉 vicinae 的 follows 行，`nix flake update vicinae`
刷新 lock，然后正常构建验证。CI 侧无需任何改动（substituter 已按
publish-cache round-8 的单行写法配置，vicinae.cachix.org 需要在
`modules/_common/nix/nixos.nix` 的系统级 substituters 里确认存在）。
