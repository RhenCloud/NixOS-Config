{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  glibc,
}:
let
  version = "27.4.4";
in
stdenv.mkDerivation {
  pname = "tokens";
  inherit version;

  src = fetchurl {
    url = "https://github.com/missuo/tokens/releases/download/v${version}/tokens-v${version}-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-13Op42MaqVf/6Yiv+cvlqqqar4IybJP44pJe7xPnSrM=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ glibc ];

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 tokens $out/bin/tokens
    runHook postInstall
  '';

  meta = {
    description = "tokens.ci CLI，AI 编码用量排行榜统计工具";
    homepage = "https://tokens.ci";
    license = lib.licenses.mit;
    mainProgram = "tokens";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
