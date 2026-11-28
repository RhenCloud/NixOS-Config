# elio：上游 package.nix 漏声明 sqlite 依赖。
# rusqlite 虽开 bundled 特性，但部分构建路径仍会发出 -lsqlite3 链接指令，
# 显式提供 libsqlite3 可避免在新 nixpkgs 实例下链接失败。
{ inputs, ... }:
_final: prev: {
  elio = inputs.elio.packages.${prev.stdenv.hostPlatform.system}.elio.overrideAttrs (old: {
    buildInputs = (old.buildInputs or [ ]) ++ [ prev.sqlite ];
  });
}
