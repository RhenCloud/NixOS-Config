{
  lib,
  stdenv,
  fetchFromGitHub,
  nodejs,
  pnpm,
  pnpmConfigHook,
  fetchPnpmDeps,
}:

let
  version = "5.0.1";

  src = fetchFromGitHub {
    owner = "nutlope";
    repo = "aicommits";
    rev = "v${version}";
    hash = "sha256-D55UAXMr9GQHnn0H5/zYM+osanLLCVO8aIVvU8AjrYE=";
  };
in
stdenv.mkDerivation {
  pname = "aicommits";
  inherit version src;

  pnpmDeps = fetchPnpmDeps {
    pname = "aicommits-pnpm-deps";
    inherit version src;
    fetcherVersion = 4;
    hash = "sha256-e3PQRDvA1lJT2wBK5C75kh/sMZjvbGRaDt9i1vMjxXs=";
  };

  nativeBuildInputs = [
    pnpm
    pnpmConfigHook
    nodejs
  ];

  buildPhase = ''
    runHook preBuild
    pnpm build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp -r dist $out/
    ln -s $out/dist/cli.mjs $out/bin/aicommits
    ln -s $out/dist/cli.mjs $out/bin/aic
    runHook postInstall
  '';

  meta = {
    description = "A CLI that writes your git commit messages for you with AI";
    homepage = "https://github.com/nutlope/aicommits";
    license = lib.licenses.mit;
    mainProgram = "aicommits";
    platforms = lib.platforms.linux;
  };
}
