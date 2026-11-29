# Go 1.27 起对 #cgo LDFLAGS 校验更严格，cronet-go 的 `-l:libcronet.a` 被拒绝，
# 需要显式允许。上游 nixpkgs master 已修复，更新 nixpkgs 后可移除此 overlay。
final: prev: {
  sing-box = prev.sing-box.overrideAttrs (old: {
    env = (old.env or { }) // {
      CGO_LDFLAGS_ALLOW = "-l:libcronet\\.a";
    };
  });
}
