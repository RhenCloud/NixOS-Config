# 微信 Linux 版 deb 下载源修复
#
# nixpkgs 的 pkgs.wechat 通过 Wayback Machine 存档下载微信 deb，但维护者
# 写的时间戳 20261120133510 并不存在：Wayback 会 302 重定向到最近的快照，
# 而"最近"随新快照产生漂移。2026-11-11 快照上线后所有下载实际拿到的是
# 4.1.13.26 的内容（hash sha256-oNuMru6NHmz+...），与 sources.json 里
# 4.1.13.29 的 hash 永久不匹配，CI 上必然失败。
#
# 修复：改用腾讯 COS 的版本化直链。腾讯的存储桶启用了对象版本控制，
# sources.json 的 upstream.x-cos-version-id 就是 4.1.13.29 的不可变版本指针，
# 带 versionId 参数下载可绕过覆盖式发布直接取回固定内容，hash 与上游一致
# （已实测 sha256-1bIcbiEYaliywv1BcSpO+Q+UUnNZMaa4UA6FxbCROws=）。
# 此方案比 Wayback 更可靠且更快（腾讯 CDN vs archive.org），上游修复后可删除。
final: prev: {
  wechat = prev.wechat.overrideAttrs (old: {
    src = prev.fetchurl {
      inherit (old.src) name hash;
      url = "https://dldir1v6.qq.com/weixin/Universal/Linux/WeChatLinux_x86_64.deb?versionId=MTg0NDQ5NDg5MTYwNzA1NzI0MTU";
    };
  });
}
