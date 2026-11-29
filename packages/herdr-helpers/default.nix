{
  lib,
  writeShellApplication,
  symlinkJoin,
  jq,
  coreutils,
  git,
}:

let
  vibe = writeShellApplication {
    name = "vibe";
    runtimeInputs = [
      jq
      coreutils
      git
    ];
    text = ''
      # 新建 worktree workspace，并布局 pi（左）/ edit（右）
      # 用法: vibe <分支名> [基于的分支，默认 main]
      branch_name="''${1:-}"
      base="''${2:-main}"

      if [[ -z "$branch_name" ]]; then
        read -r -p "新分支名: " branch_name
      fi
      [[ -n "$branch_name" ]] || {
        echo "分支名为空" >&2
        exit 1
      }

      repo_root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
        echo "不在 git 仓库内" >&2
        exit 1
      }
      repo="$(basename "$repo_root")"

      out="$(herdr worktree create \
        --cwd "$repo_root" \
        --branch "rhencloud/$branch_name" \
        --base "$base" \
        --label "$repo@$branch_name" \
        --focus)"

      root="$(jq -r '.result.root_pane.pane_id // empty' <<<"$out")"
      ws="$(jq -r '.result.workspace.workspace_id // empty' <<<"$out")"
      if [[ -z "$root" ]]; then
        echo "worktree 创建失败: $out" >&2
        exit 1
      fi

      right="$(herdr pane split --pane "$root" --direction right --ratio 0.5 \
        | jq -r '.result.pane.pane_id')"

      herdr pane run "$root" "pi"
      herdr pane run "$right" "edit"

      echo "workspace $ws（$repo@$branch_name）就绪：左 pi / 右 edit"
    '';
  };

  elio-pane = writeShellApplication {
    name = "elio-pane";
    runtimeInputs = [
      jq
      coreutils
    ];
    text = ''
      # 在右侧新 pane 打开 elio
      pane="$(herdr pane split --current --direction right --ratio 0.4 \
        | jq -r '.result.pane.pane_id')"
      if [[ -z "$pane" || "$pane" == "null" ]]; then
        echo "pane 创建失败" >&2
        exit 1
      fi
      herdr pane run "$pane" "elio"
    '';
  };

  hkeys = writeShellApplication {
    name = "hkeys";
    text = ''
      cat <<'EOF'
      herdr / nvim 键位速查

      通用
        alt+space            herdr prefix
        alt+h / alt+l        上一个 / 下一个 tab
        alt+j / alt+k        下一个 / 上一个 workspace（项目）
        alt+i / alt+o        上一个 / 下一个 agent
        prefix+h/j/k/l       焦点切 pane

      工作区
        prefix+p             项目选择（herdr-plus）
        prefix+shift+v       vibe：新建并行 worktree（pi + edit）
        prefix+shift+g       worktree 切换/创建（默认分支）
        prefix+shift+c       worktree 切换/创建（当前分支）
        prefix+shift+r       worktree 切换/创建（本地或远程）
        prefix+shift+d       删除 worktree
        prefix+shift+m       合并（squash）
        prefix+shift+n       合并（保留每个提交）

      编辑与浏览
        ctrl+shift+e         在右侧 pane 打开 elio
        e                    启动 elio
        v / vi / vim         启动 edit（workspace 级共享 nvim）
        EDITOR               已指向 edit

      审查
        prefix+r             reviewr 开/关
      EOF
    '';
  };
in
symlinkJoin {
  name = "herdr-helpers";
  paths = [
    vibe
    elio-pane
    hkeys
  ];
  meta = {
    description = "herdr 易用性脚本：vibe / elio-pane / hkeys";
    platforms = lib.platforms.linux;
  };
}
