{
  inputs,
  pkgs,
  ...
}:

{
  rhen.herdrPlugins.tab-rename = {
    id = "rhencloud.tab-rename";
    package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.herdr-tab-rename;
  };

  # 只负责 PWD / ssh 的 tab 自动命名；agent 状态由 pi-herdr 接管
  xdg.configFile."fish/conf.d/94-herdr-tab-rename.fish".text = ''
    function __herdr_rename_tab_on_pwd --on-variable PWD
      set -q HERDR_ENV; or return
      herdr-tab-rename on-pwd
    end

    function ssh --wraps="ssh"
      if set -q HERDR_ENV
        set -l host ""
        for arg in $argv
          if not string match -q -- '-*' "$arg"
            set host $arg
            break
          end
        end
        if test -n "$host"
          herdr-tab-rename on-ssh --host "$host"
        end
      end
      command ssh $argv
      set -l ssh_exit $status
      if set -q HERDR_ENV
        herdr-tab-rename on-pwd
      end
      return $ssh_exit
    end

    __herdr_rename_tab_on_pwd
  '';
}
