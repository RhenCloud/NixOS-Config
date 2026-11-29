{
  lib,
  writeShellApplication,
  coreutils,
}:

writeShellApplication {
  name = "edit";

  runtimeInputs = [ coreutils ];

  text = ''
    # herdr workspace 级 nvim server：
    # 同一 worktree（workspace）内的所有 tab/pane 共用同一个 nvim 实例，
    # 不同 worktree 各自独立，LSP 根目录不串。
    # 不在 herdr 内时退化为直接 exec nvim。
    if [[ "''${HERDR_ENV:-}" != "1" || -z "''${HERDR_WORKSPACE_ID:-}" ]]; then
      exec nvim "$@"
    fi

    runtime="''${XDG_RUNTIME_DIR:-/tmp}"
    ws="''${HERDR_WORKSPACE_ID//:/-}"
    sock="''${runtime}/nvim-herdr-$(id -u)-ws-''${ws}.sock"

    # 已有存活 server 时投递到该实例
    if [[ -S "$sock" ]] && timeout 2 nvim --server "$sock" --remote-expr '1' >/dev/null 2>&1; then
      exec nvim --server "$sock" --remote-silent "$@"
    fi

    # 否则清理陈旧 socket，冷启动新 server
    rm -f "$sock"
    exec nvim --listen "$sock" "$@"
  '';

  meta = {
    description = "在 herdr workspace 内共享 nvim server 的编辑器入口";
    platforms = lib.platforms.linux;
  };
}
