# AGENTS.md

RhenCloud 的 NixOS 系统配置，使用 **Snowveil** 以 Nix flake 管理。

## 仓库结构

```text
flake.nix                              # inputs + snowveil.lib.mkFlake 入口
flake/extra-outputs.nix                # 仅保留 ISO 等非约定 outputs
apps/<name>/default.nix                # 自动发现的 flake app
checks/<name>/default.nix              # 自动发现的 flake check
shells/<name>/default.nix              # 自动发现的 devShell
formatter/default.nix                  # flake formatter
deploy/default.nix                     # deploy-rs 节点配置
hosts/<host>/                           # NixOS 主机入口；meta.nix 必须声明 system
homes/<user>/<host>.nix                # 每用户、每主机的 Home Manager 入口
modules/_common/                       # 所有角色共享模块
modules/desktop/                       # desktop 角色模块
modules/dev/                           # dev 角色的 Home Manager 开发环境
modules/server/                        # server 角色模块
modules/desktop/roles/nixos.nix        # 桌面角色能力聚合
modules/dev/options.nix                # 开发角色共享 option
modules/dev/home.nix                   # 开发角色 Home Manager 聚合
modules/dev/<name>/{options,home}.nix  # 独立开发能力模块
modules/server/roles/nixos.nix         # 服务器角色能力聚合
packages/<name>/default.nix            # 自动发现的自定义包
packages/<system>/<name>/default.nix   # 明确限定架构的推荐包布局
overlays/<name>/default.nix            # 自动发现的 overlay
secrets/                               # sops 加密密钥
patches/                               # 本地补丁
scripts/                               # 维护脚本（attic-push、hash 更新等）
users/<user>/                          # 用户元数据（meta.nix + default.nix）
profiles/<profile>.nix                 # 主机级模块 profile（meta.nix 的 profiles 字段选择）
services/attic/                        # 非 NixOS 服务的部署资料（docker compose 等）
```

## Snowveil 约定

入口使用嵌套命名空间，不使用已弃用的扁平参数：

```nix
inputs.snowveil.lib.mkFlake {
  inherit inputs systems;

  nixpkgs.config = {
    allowUnfree = true;
  };

  outputs = {
    extra = import ./flake/extra-outputs.nix { inherit inputs; };
    expected = {
      hosts = [ "nixos-desktop" ];
      homes = [ "rhencloud@nixos-desktop" ];
    };
  };
}
```

必须声明 `flake-schemas` input 以启用 `schemas` output，让 `nix flake show` 正确识别自定义 outputs：

```nix
flake-schemas = {
  url = "github:DeterminateSystems/flake-schemas";
};
```

自动发现映射：

- `hosts/<host>/default.nix` + `hosts/<host>/meta.nix` → `nixosConfigurations.<host>`
- `homes/<user>/<host>.nix` → `homeConfigurations."<user>@<host>"`
- `packages/<name>/default.nix` → `packages.<system>.<name>`
- `packages/<system>/<name>/default.nix` → 指定架构的 `packages.<system>.<name>`
- `overlays/<name>/default.nix` → `overlays.<name>`
- `apps/<name>/default.nix` → `apps.<system>.<name>`
- `checks/<name>/default.nix` → `checks.<system>.<name>`
- `shells/<name>/default.nix` → `devShells.<system>.<name>`
- `formatter/default.nix` → `formatter.<system>`
- `deploy/default.nix` → `deploy`

主机元数据：

```nix
# hosts/<host>/meta.nix
{
  system = "x86_64-linux";
  roles = [
    "desktop"
    "dev"
  ];
  home.embed = true;
}
```

- `system` 必须在 `meta.nix` 显式声明，不再写入目录后缀。
- `roles`、`home.embed`、`home.useGlobalPkgs` 只写在 `meta.nix`。
- `default.nix` 只由 NixOS module system 求值，不要在其中写框架元数据。

`meta.nix` 还支持 `snowveil` 属性集，在模块系统求值前选择模块、overlay 与 package：

```nix
{
  snowveil = {
    modules.desktop.gaming.enable = false;
    overlays.unstable.enable = false;
    packages.helix = {
      enable = true;
      scope = "system"; # 或 "home"
    };
  };
}
```

模块 magic 文件：

- `options.nix`：NixOS 与 Home Manager 两侧优先加载，只声明共享 option 接口。
- `default.nix`：NixOS 与 Home Manager 两侧加载，只放平台中性的共享实现。
- `nixos.nix`：仅 NixOS。
- `home.nix`：仅 Home Manager。
- `mod.nix` 和其他普通 `.nix` 文件不会自动加载，必须由 magic 文件显式 import。
- 模块目录可通过 `meta.nix` 声明 `requires`、`after`、`before`、`wants`、`conflicts`；只有存在明确依赖时才添加。
- 角色聚合器的 `meta.nix` 应 `requires` 它实际设置选项的模块；读取 `config.rhen.*` 的模块应依赖 `_common.options`，避免主机覆盖禁用后出现延迟的 option 缺失。

角色规则：

- `modules/_common/` 始终注入。
- `modules/<role>/` 的 `nixos.nix` / `home.nix` 只注入 `meta.nix` 中匹配该角色的主机和 home。
- `modules/**/options.nix` 与 `modules/**/default.nix` 始终注入。
- 角色能力仍由 `rhen.roles.<role>.enable` 聚合启用。

## 当前主机和用户

- `nixos-desktop`：desktop + dev，用户 `rhencloud`
- `yc-hk-1`：server，用户 `rhencloud`、`wyf9`、`advan10`
- `nixos-homeserver`：server，用户 `rhencloud`
- `hd-sg-1`：server（BIOS 虚拟机，最小配置），`home.embed = false`
- `iso`：安装镜像，无角色

`meta.nix` 的 `profiles` 字段选择 `profiles/<name>.nix` 中的模块列表（如 `desktop`、`dev`、`server`），决定该主机加载哪些 dotpath 模块；`roles` 控制角色作用域目录的注入，两者互补：roles 选角色，profiles 做模块级精排。

`yc-hk-1` 的 Home Manager profiles 通过 deploy-rs 独立部署。`hosts/yc-hk-1/meta.nix` 使用 `home.embed = false`，框架仍生成独立 `homeConfigurations`，但不向 NixOS 嵌入 Home Manager。

## 配置要点

- 主用户：`rhencloud`。系统 shell 的自动 fish 切换仅作用于主用户，其他用户保持其显式 shell。
- 频道：`nixos-unstable`。
- `stateVersion`：`27.05`。
- 窗口管理器：Hyprland、Niri、Mango。
- 主题：Dracula（由 `modules/desktop/theme/` 手写实现 GTK/Qt/Kvantum/KDE 联动，未使用 Stylix）。
- Nix 格式化：nixfmt-rfc-style（`nixfmt`）。
- `modules/_common/externals/nixos.nix` 通过 `snowveil.homeManager.backupFileExtension = "backup"` 安全配置嵌入式 HM 备份策略。
- `allowUnfree` 与 `permittedInsecurePackages` 由 `flake.nix` 的 `nixpkgs.config` 统一控制。
- `outputs.expected` 用于防止关键 hosts、homes、packages、apps 在重构中静默丢失。
- `hardware-configuration.nix` 不要手动修改；使用 `nixos-generate-config` 重新生成。

## pi 模型列表

`~/.pi/agent/models.json` 是**运行时文件**，不再由 Nix 渲染：

- 仓库里的 `modules/dev/pi/models.seed.json` 只是种子，激活时仅在目标缺失或仍是旧的只读软链时复制一次。
- 模型列表用 `pi-models sync` 从各 provider 的 `<baseUrl>/models` 拉取后写入，改完在 pi 里重开 `/model` 即生效，无需重建系统。
- `apiKey` 使用 `!cat $HOME/.config/sops-nix/secrets/<name>` 形式，密钥不进 Nix store，也不进 models.json 本体。
- 能力元数据按「上游 `opencode_v2.capabilities` > models.dev > 现有条目」的优先级合并：中转站不返回能力信息时，会用 models.dev（缓存在 `~/.pi/agent/models.dev-cache.json`，24h）按归一化 id 补全 `reasoning` / `input` / `contextWindow` / `maxTokens`；三方都未知的裸 id 默认假设支持思考（图像/嵌入类 id 除外），保证能调思考等级。
- 手工修正放在 `~/.pi/agent/models.overrides.json`，支持 `exclude` 通配排除和按 `provider/id` 覆盖字段，优先级高于所有自动来源。
- 只想本次收录部分模型时用 `pi-models sync --pick`：打印带编号的上游清单，输入 `1 3 5-9` 勾选，`a` / `n` 全选全不选，回车跳过该 provider。选择**只影响本次**，不带 `--pick` 的 sync 会重新拉全量。
- 非 OpenAI 兼容端点（如 `chibang-claude` 的 `anthropic-messages`）没有等价的 `/models` 接口，模型列表仍在种子文件里手工维护。

常用命令：

```bash
pi-models diff            # 对比上游，只报告不写入
pi-models sync            # 同步到 ~/.pi/agent/models.json
pi-models sync --pick     # 交互勾选本次要同步的模型（只影响本次）
pi-models list            # 查看当前配置
pi-models export-seed     # 把当前配置回写为仓库种子文件
```

## 外部模块与 overlays

外部模块按目标拆分：

```text
modules/_common/externals/home.nix
modules/_common/externals/nixos.nix
modules/desktop/externals/home.nix
modules/desktop/externals/nixos.nix
```

不要把 NixOS-only 模块导入 Home Manager，反之亦然。

框架自动导出并应用 `self.overlays`。自动发现的 overlays 与 `nixpkgs.config` 统一用于 NixOS、独立/嵌入式 Home Manager、packages、checks、devShells、apps 和 formatter。不要在模块中重复配置 `nixpkgs.overlays` 或 `nixpkgs.config`。

## 模块聚合注意事项

`modules/dev/` 的组织规则：

- 根目录只保留 `options.nix`、`home.nix` 和依赖图 `meta.nix`。
- `options.nix` 声明 `rhen.roles.dev.enable`。
- `home.nix` 只在 role 启用时聚合各开发能力，不直接 import 实现文件。
- 每项能力放在独立子目录，通过 `options.nix` / `home.nix` magic 文件自动发现。
- `lucy/mod.nix` 作为当前禁用的非 magic 实现保留，不会被框架自动发现。

在假定模块生效前，先确认它是 magic 文件，或已被相应聚合器 import。

## Secrets

由 sops-nix 管理：

```text
secrets/common.yaml
secrets/hosts/<host>.yaml
```

编辑密钥：

```bash
sops secrets/common.yaml
sops secrets/hosts/nixos-desktop.yaml
```

模块规则：

- 使用 `config.sops.secrets."<name>".path`。
- 使用 `sops.templates` 渲染含秘密的完整配置。
- 使用 `snowveil.sops.secret` helper 指定密钥来源，**不要**手写 `self.outPath + "/secrets/..."`：

  ```nix
  sops.secrets."password-hash" =
    snowveil.sops.secret { source = "common"; }
    // { neededForUsers = true; };

  sops.secrets."mihomo-proxies" =
    snowveil.sops.secret {
      source = "host";
      host = "nixos-desktop";
    }
    // { owner = "root"; };
  ```

- `snowveil.sops.secret { source = "host"; }` 省略 host 时返回动态 NixOS module；只有适合放入 `imports` 且不需要条件声明或追加 owner/mode 时才使用。独立 Home Manager 配置继续显式指定 host。
- Home Manager 通过 `mkOutOfStoreSymlink "/run/secrets/templates/<file>"` 引用 NixOS 渲染结果。
- 绝不使用 `builtins.readFile` 读取密钥。

## 常用命令

```bash
nix run .#build -- nixos-desktop
nix run .#test -- nixos-desktop
nix run .#switch -- nixos-desktop
nix run .#deploy -- yc-hk-1

nixos-rebuild build --flake .#nixos-desktop
nix build '.#homeConfigurations."rhencloud@nixos-desktop".activationPackage'

nix flake update
nix flake update <input-name>
nix flake check --all-systems
nix diff-closures /run/current-system result
sudo nixos-rebuild switch --rollback
sudo nix-collect-garbage -d
nix develop .#python
```

求值尚未加入 Git index 的迁移文件时使用 path flake：

```bash
nix eval "path:$PWD#nixosConfigurations.nixos-desktop.config.system.build.toplevel.drvPath" \
  --raw --option allow-import-from-derivation true
```

## 常见修改模式

### 新增 Home Manager 模块

创建 `modules/<scope>/<name>/home.nix`。如果需要共享 option，再创建 `options.nix`。普通辅助文件必须从 `home.nix` 导入。

### 新增 NixOS 模块

创建 `modules/<scope>/<name>/nixos.nix`。如果需要共享 option，再创建 `options.nix`。普通辅助文件必须从 `nixos.nix` 导入。

### 新增角色

1. 创建 `modules/<role>/options.nix`，定义 `rhen.roles.<role>.enable`。
2. 按目标创建 `modules/<role>/nixos.nix` 或 `modules/<role>/home.nix`，聚合角色能力。
3. 在主机的 `meta.nix` 中加入 `roles = [ "<role>" ];`。
4. 在对应的 NixOS 主机或 Home Manager 入口中启用 `rhen.roles.<role>.enable = true;`。

### 新增主机

1. 创建 `hosts/<host>/meta.nix`，至少声明 `system` 与 `roles`。
2. 创建 `hosts/<host>/default.nix`，放入 hostname、hostPlatform 和机器专属配置。
3. 放入 `hardware-configuration.nix` 或 disko 配置。
4. 按需创建 `homes/<user>/<host>.nix`。
5. 将关键 output 名加入 `flake.nix` 的 `outputs.expected`。

### 新增 flake input

1. 在 `flake.nix` 添加 input。
2. 外部模块加入对应 `externals/home.nix` 或 `externals/nixos.nix`。
3. app/check/package/shell/deploy 配置放入对应约定目录；只有非约定 output 才加入 `flake/extra-outputs.nix`。

## 检查流程

```bash
find . -path './.git' -prune -o -path './result' -prune -o -name '*.nix' -type f -print0 \
  | xargs -0 -n1 nix-instantiate --parse
nixfmt --check $(find . -path './.git' -prune -o -path './result' -prune -o -name '*.nix' -type f -print)
statix check .
deadnix --fail -L .
nix flake check --all-systems --option allow-import-from-derivation true
```

## 风格与安全

- 代码注释和面向用户的字符串使用简体中文。
- 不主动 commit / push，除非用户明确要求。
- 不回滚已有迁移改动。
- 不修改 `wallpapers` 特殊条目。
- 不修改 `hardware-configuration.nix`。
- 不把密钥或运行时明文放入 Nix store。
