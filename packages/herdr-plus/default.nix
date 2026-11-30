{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
let
  version = "0.1.24";
in
buildGoModule {
  pname = "herdr-plus";
  inherit version;

  src = fetchFromGitHub {
    owner = "cloudmanic";
    repo = "herdr-plus";
    rev = "v${version}";
    hash = "sha256-2NnPlZSPBoZa22A02q/FQLm1a7+FH/tCzALZSpP5rkQ=";
  };

  vendorHash = "sha256-im2gPhLarMf1w/8rhxbOe9EhUdvseffukT9tqU4EEXI=";

  doCheck = false;

  ldflags = [
    "-s"
    "-w"
    "-X internal/version.Version=${version}"
  ];

  postInstall = ''
    mkdir -p $out/share/cloudmanic.herdr-plus/bin
    cp herdr-plugin.toml $out/share/cloudmanic.herdr-plus/herdr-plugin.toml
    cp $out/bin/herdr-plus $out/share/cloudmanic.herdr-plus/bin/herdr-plus
  '';

  meta = {
    description = "Herdr plugin that adds projects and quick actions";
    homepage = "https://github.com/cloudmanic/herdr-plus";
    license = lib.licenses.mit;
    mainProgram = "herdr-plus";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
}
