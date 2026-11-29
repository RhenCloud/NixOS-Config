{
  lib,
  python3,
  writeShellApplication,
}:

writeShellApplication {
  name = "pi-models";

  runtimeInputs = [ python3 ];

  text = ''
    exec python3 ${./pi_models.py} "$@"
  '';

  meta = {
    description = "同步 pi 自定义 provider 的模型列表";
    longDescription = ''
      从各 provider 的 <baseUrl>/models 拉取模型列表，写入 pi 的
      <agent-dir>/models.json。支持 sync / diff / list / export-seed。
    '';
    platforms = lib.platforms.linux;
  };
}
