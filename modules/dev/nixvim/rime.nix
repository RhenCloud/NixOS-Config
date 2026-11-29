{
  pkgs,
  lib,
  config,
  ...
}:
let
  luanativeobjects = pkgs.stdenv.mkDerivation {
    name = "luanativeobjects";
    src = pkgs.fetchFromGitHub {
      owner = "Neopallium";
      repo = "LuaNativeObjects";
      rev = "9259044a23d176fff1f5bf6379635f53f377aeef";
      sha256 = "sha256-wdFdvomS395jhG4oeUuaUO/i6KYFX6k+MmiC+B+9o3o=";
    };
    buildInputs = [ pkgs.luajit ];
    buildPhase = "true";
    installPhase = ''
      mkdir -p "$out/bin" "$out/share/lua/5.1"
      substituteInPlace bin/native_objects \
        --replace '/usr/bin/env lua' '${pkgs.luajit}/bin/luajit'
      cp bin/native_objects "$out/bin/"
      chmod +x "$out/bin/native_objects"
      cp *.lua "$out/share/lua/5.1/"
      cp -r native_objects "$out/share/lua/5.1/"
    '';
  };

  rime-nvim = pkgs.vimUtils.buildVimPlugin {
    name = "rime-nvim";
    src = pkgs.fetchFromGitHub {
      owner = "rimeinn";
      repo = "rime.nvim";
      rev = "3822efea8b120662f3695c4eda66d605b070ca57";
      sha256 = "0nh3swbq4cn3gr00w14rd75pkn0s5bnnwjddvn6ggglsawh03fsl";
    };

    buildInputs = with pkgs; [
      librime
      luajit
    ];
    nativeBuildInputs = with pkgs; [
      xmake
      pkg-config
      patchelf
      git
      luanativeobjects
    ];

    LUA_PATH = "${luanativeobjects}/share/lua/5.1/?.lua;${luanativeobjects}/share/lua/5.1/?/init.lua;;";

    prePatch = "sed -i -e '/add_requires/d' -e '/add_packages/d' xmake.lua";

    preBuild = ''
      export XMAKE_GLOBALDIR="$NIX_BUILD_TOP/xmake"
      export PATH="${luanativeobjects}/bin:$PATH"
    '';

    buildPhase = ''
      runHook preBuild
      xmake f --yes --includedirs="${pkgs.librime}/include" --linkdirs="${pkgs.librime}/lib" --ldflags="-lrime"
      xmake --yes
      runHook postBuild
    '';

    postInstall = ''
      mkdir -p "$out/lua"
      cp -r lua/* "$out/lua/"
      for pkg in packages/*/lua; do
        [ -d "$pkg" ] && cp -r --no-preserve=mode "$pkg"/* "$out/lua/"
      done
      find build -name "*.so" -exec cp -t "$out/lua/" {} \;
      for f in "$out/lua/"*.so; do
        [ -f "$f" ] && patchelf --set-rpath "${pkgs.librime}/lib:${pkgs.luajit}/lib:${pkgs.stdenv.cc.cc.lib}/lib" "$f"
      done
      # packages/vim 是给独立 luajit 进程用的 Neovim 标准库副本（vim.uri、vim.fs、
      # vim.iter、vim.json …）。把它装进插件的 lua/ 会排在 $VIMRUNTIME 之前，
      # 直接覆盖 Neovim 自己的同名模块；那副本已经过期，缺少 vim.uri_from_bufnr，
      # 会让每次 LSP 附加都在 vim/lsp.lua 的 buf_attach_client 里抛 E5108。
      # 插件运行时用的是真正的 Neovim 运行时，不需要这份副本。
      rm -rf "$out/lua/vim"
    '';

    doCheck = false;
    meta = {
      homepage = "https://github.com/rimeinn/rime.nvim";
      description = "Rime input method for Neovim";
      license = lib.licenses.gpl3Only;
    };
  };
in
with lib;
mkIf config.rhen.nixvim.enable {
  programs.nixvim = {
    extraPlugins = [ rime-nvim ];
    extraConfigLua = ''
      local ok, Rime = pcall(require, 'rime.nvim.rime')
      if ok then
        local rime = Rime()
        rime:create_autocmds()
        vim.keymap.set('i', '<C-^>', rime:toggle_cb())
        vim.keymap.set('i', '<C-@>', rime:enable_cb())
        vim.keymap.set('i', '<C-_>', rime:disable_cb())
      end
    '';
  };
}
