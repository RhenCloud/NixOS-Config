# GnuPG 2.5.x（stable）后量子加密（Kyber/ML-KEM, FIPS-203）版本
#
# nixpkgs 当前仍停留在 2.4.9（上游 2.4 已 EOL），而 2.5.x 系列自 2025 年末
# 起被上游宣布为稳定生产版本。本 overlay 使用 freepg 预补丁源码包
# （https://freepg.org，Fedora / Arch / Debian 共同采用的补丁集），
# 保持与 OpenPGP 生态的互操作性。
#
# freepg 仓库只发布 git snapshot（无 configure），需要 autoreconfHook。
# 上游 nixpkgs 注释里提到的 autoreconf 副作用（开发版警告 / 智能卡问题）
# 针对的是上游开发分支构建；freepg 的补丁集本身已处理好版本字符串，
# 且 pcsc 链接通过 postPatch 显式修正，风险可控。
final: prev: {
  # 注意：不覆盖 pkgs.gnupg 本体！gpgme 依赖 gnupg，若全局替换会导致
  # KDE/ffmpeg 等数百个包的 drv hash 变化从而脱离二进制缓存。
  # 以独立属性 gnupg25 提供，仅在 systemPackages / gpg-agent 中使用。
  gnupg25 = prev.gnupg.overrideAttrs (old: rec {
    version = "2.5.21";

    src = prev.fetchurl {
      url = "https://gitlab.com/freepg/gnupg/-/archive/gnupg-${version}-freepg/gnupg-gnupg-${version}-freepg.tar.gz";
      hash = "sha256-XdAVIZfK3jSnLb1498QxZ4SB6yoX+e+V+1n/4y56YnY=";
    };

    # freepg snapshot 没有预生成的 configure，需要 autogen.sh 生成；
    # 且 audit-events.h / status-codes.h 等内置文件只在 maintainer mode 下生成。
    # 文档图（gnupg-module-overview.png 等）不构建：上游正式 tarball 里是
    # 预生成产物，snapshot 里现场用 convert/fig2dev 生成纯粹是故障源
    # （fig2dev 在 CI 上间歇性 Broken pipe，与并行无关），用户也根本不看。
    # 见 postPatch 里的 BUILT_SOURCES 剔除；因此不需要 fig2dev/imagemagick。
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
      prev.autoreconfHook
    ];

    preConfigure = ''
      ./autogen.sh
    '';

    configureFlags = (old.configureFlags or [ ]) ++ [ "--enable-maintainer-mode" ];

    # 上游 freepg 补丁已包含在源码包中；fix-libusb-include-path.patch 不适用于
    # snapshot（patch 的是生成的 configure，而这里由 autogen.sh 生成）。
    # tarball-release-version.patch：git snapshot 在非 git 环境下 autogen.sh 会标记为
    # beta 开发版（NOTE: THIS IS A DEVELOPMENT VERSION），但这是 freepg 正式发布的
    # stable 源码，修正为发布版本号。
    patches = [ ./tarball-release-version.patch ];

    # freepg 补丁 0028 已恢复 keyserver 默认回退（hkps://keyserver.ubuntu.com），
    # snapshot 中没有预生成的 configure，原 nixpkgs 针对 configure 的替换不适用。
    # 仅保留 pcsc 库路径修正（针对 scd/scdaemon.c）。
    # doc/Makefile.am：把 4 个文档图从 BUILT_SOURCES 剔除，彻底避开
    # fig2dev 现场生成步骤；保留 defsincdate/defs.inc（texinfo 手册构建需要）。
    postPatch =
      prev.lib.optionalString (prev.stdenv.hostPlatform.isLinux) ''
        sed -i 's,"libpcsclite\.so[^"]*","${prev.lib.getLib prev.pcsclite}/lib/libpcsclite.so",g' scd/scdaemon.c
      ''
      + ''
        sed -i '/^BUILT_SOURCES/,/defs\.inc/ {
          s/gnupg-module-overview\.png//
          s/gnupg-module-overview\.pdf//
          s/gnupg-card-architecture\.png//
          s/gnupg-card-architecture\.pdf//
        }' doc/Makefile.am
      '';
  });
}
