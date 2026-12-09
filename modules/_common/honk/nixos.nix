# honk：daeuniverse 的 dae 后继（Rust + eBPF 透明代理），实验性替代 mihomo。
#
# 架构：
#   - 配置 = 仓库内基础配置(config.dae) + sops 秘密片段(secrets/honk.yaml，
#     存 subscription/node/group 定义，订阅 URL 本身是秘密)，
#     systemd ExecStartPre 拼接为 /run/honk/config.dae，权限 0640。
#   - 面板：native API + 内嵌 doona，监听 127.0.0.1:9527；
#     Clash 兼容 API 备用在 127.0.0.1:9090。
#   - 与 rhen.services.mihomo 互斥（assertion 强制）。
#
# ⚠️ honk 处于 alpha 阶段：TC/cgroup hook、dae0/daens、sysctl、NFQUEUE
# 都会被动到，故障半径与 mihomo 相同甚至更大，Restart=always 兜底。
{
  config,
  inputs,
  lib,
  pkgs,
  snowveil,
  ...
}:
let
  cfg = config.rhen.services.honk;
  package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.honk;
  baseConfig = pkgs.writeText "honk-base.dae" (builtins.readFile ./config.dae);
  # secrets/honk.yaml 是 YAML 外壳（便于 sops 按 key 加密 url 等敏感值），
  # 内含三个多行字符串，合并时拼成 dae DSL 的三个顶层块：
  #   subscription_lines / node_lines / group_lines
  mergeScript = pkgs.writeShellScript "honk-merge" ''
    install -Dm640 /dev/null /run/honk/config.dae
    cat ${baseConfig} > /run/honk/config.dae
    ${lib.getExe pkgs.yq-go} -r '
      "subscription {\n" + .subscription_lines + "\n}",
      "node {\n" + .node_lines + "\n}",
      "group {\n" + .group_lines + "\n}"
    ' ${config.sops.secrets."honk-config".path} >> /run/honk/config.dae
    chmod 640 /run/honk/config.dae

    # geo 资产：honk 不会自动下载缺失的 geosite/geoip，缺失时 geo 匹配器静默失效。
    # 从 nixpkgs 播种；面板更新过（文件更新）则不覆盖。
    for pair in \
      "${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat geosite.dat" \
      "${pkgs.v2ray-geoip}/share/v2ray/geoip.dat geoip.dat"; do
      set -- $pair
      if [ ! -f "/var/lib/honk/$2" ] || [ "$1" -nt "/var/lib/honk/$2" ]; then
        install -m644 "$1" "/var/lib/honk/$2"
      fi
    done
  '';
in
{
  options.rhen.services.honk = {
    enable = lib.mkEnableOption "honk eBPF 透明代理（实验性，替代 mihomo）";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(config.rhen.services.mihomo.enable or false);
        message = "rhen.services.honk 与 rhen.services.mihomo 互斥：两者都会劫持本机流量路径，只能启用一个。";
      }
    ];

    sops.secrets."honk-config" = {
      sopsFile = snowveil.projectSource + "/secrets/honk.yaml";
      key = "";
      owner = "root";
      mode = "0400";
    };

    systemd.services.honk = {
      description = "honk eBPF transparent proxy";
      documentation = [ "https://github.com/daeuniverse/honk" ];
      after = [
        "network-online.target"
        "sops-install-secrets.service"
      ];
      wants = [ "network-online.target" ];
      requires = [ "sops-install-secrets.service" ];
      wantedBy = [ "multi-user.target" ];
      conflicts = [ "mihomo.service" ];
      startLimitIntervalSec = 300;
      startLimitBurst = 5;
      serviceConfig = {
        Type = "notify";
        User = "root";
        # honk 承载透明代理路径，崩溃或异常退出必须自动拉起，否则全系统断网
        Restart = "always";
        RestartSec = 5;
        TimeoutStartSec = 120;
        TimeoutStopSec = 30;
        LimitNPROC = 4096;
        LimitNOFILE = 1048576;
        # eBPF map 在内核 5.11 前计入 locked memory；保留无害
        LimitMEMLOCK = "infinity";
        OOMScoreAdjust = -100;
        RuntimeDirectory = "honk";
        RuntimeDirectoryMode = "0700";
        StateDirectory = "honk";
        StateDirectoryMode = "0750";
        ExecStartPre = mergeScript;
        ExecStart = "${lib.getExe package} --disable-timestamp -c /run/honk/config.dae --data-dir /var/lib/honk";
        ExecReload = "${lib.getExe package} reload -c /run/honk/config.dae --data-dir /var/lib/honk";
      };
    };

    # 面板与 CLI 日常操作入口
    environment.systemPackages = [ package ];
  };
}
