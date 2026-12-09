{ snowveil, ... }:
{
  # sleepy 上报用的共享 token 密钥声明。
  # piri（niri）与 umbra（umbriel）各自渲染自己的模板，
  # 但密钥只需在这里声明一次，避免两边重复声明导致冲突。
  sops.secrets."sleepy-token" = snowveil.sops.secret { source = "common"; };
}
