{
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.rhen.hm-luciole;
in
{
  options.rhen.hm-luciole.enable = mkEnableOption "Luciole (Home Manager)";

  config = mkIf cfg.enable {
    programs.luciole = {
      enable = true;
      settings = ./luciole/config.toml;
    };

  };
}
