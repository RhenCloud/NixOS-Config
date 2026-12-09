# honk：daeuniverse 的 dae 后继，Rust 编写的 eBPF 透明代理引擎。
# 使用上游 release 的静态 musl 二进制（full 构建：内嵌 eBPF 对象、
# native API + Clash API、内嵌 doona/doona-lite 面板资源）。
#
# 注意：honk 处于 alpha 阶段，此处打包的是 beta 预编译产物；
# 升级时只需更新 version 与下方对应架构的 hash。
{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  version = "0.1.0-beta.7";

  sources = {
    x86_64-linux = {
      url = "https://github.com/daeuniverse/honk/releases/download/v${version}/honk-core-v${version}-x86_64-unknown-linux-musl-full.tar.gz";
      hash = "sha256-nz0iSo3OOPfhUcYUB6tu3bPHoYJ18T6zdDMCsaEgxmw=";
    };
    aarch64-linux = {
      url = "https://github.com/daeuniverse/honk/releases/download/v${version}/honk-core-v${version}-aarch64-unknown-linux-musl-full.tar.gz";
      hash = "sha256-J/fsJAdm8BR/MJ3NRjk7uKIMdmEUBSOiAldNiTCeOY0=";
    };
  };

  src =
    sources.${stdenvNoCC.hostPlatform.system}
      or (throw "honk: 不支持的平台 ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "honk";
  inherit version;

  src = fetchurl {
    inherit (src) url hash;
  };

  # 上游发布物是 tar.gz，fetchurl 不解包，手动解开
  unpackPhase = ''
    mkdir source && tar xzf $src -C source --strip-components=1
  '';
  sourceRoot = "source";

  installPhase = ''
    runHook preInstall
    install -Dm755 honk-core $out/bin/honk-core
    runHook postInstall
  '';

  meta = {
    description = "dae 的后继：Rust 编写的实验性 eBPF 透明代理引擎（alpha）";
    homepage = "https://github.com/daeuniverse/honk";
    license = lib.licenses.agpl3Only;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "honk-core";
  };
}
