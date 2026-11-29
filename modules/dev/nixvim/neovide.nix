{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
mkIf config.rhen.nixvim.enable {

  home.packages = with pkgs; [ neovide ];

  xdg.configFile."neovide/config.toml".text = ''
    font = { size = 14.0, normal = ["Maple Mono NF CN", "Noto Sans Mono CJK SC", "monospace"], features = { Onum = [] } }
    padding_top = 15
    padding_bottom = 10
    padding_left = 15
    padding_right = 15
    corner_radius = 12
    fullscreen = false
    maximized = false
    transparency = 0.92
    blur = true
    # 必须关闭：edgy 重排边框布局时会短时间内多次改变窗口几何
    # （neo-tree 先以全宽浮窗创建，再被 edgy 转成 32 列分屏；启动阶段
    # 同一 FileType/BufWinEnter/WinResized 事件会触发多轮 Layout.layout）。
    # 终端里这些中间态不可见，但 Neovide 会把每一轮都当作一次窗口动画
    # 播放，表现为侧边栏反复滑出滑入 / 来回开合切换。
    animated_windows = false
    window_animation_time = 0.15
    opacity_change_time = 0.2
    cursor_animation_length = 0.08
    cursor_trail_size = 0.3
    cursor_antialiasing = true
    cursor_vfx_mode = "pixiedust"
    cursor_vfx_opacity = 200.0
    cursor_vfx_particle_lifetime = 1.2
    cursor_vfx_particle_density = 7.0
    cursor_vfx_particle_speed = 10.0
    cursor_default_size = 1.0
    cursor_scale_animation = true
    float_corner_radius = 8
    float_shadow = true
    float_blur_amount = 4
    float_opacity = 0.95
    scroll_animate_position = true
    scroll_animation_length = 0.15
    scroll_lines_to_scroll = 8
    vsync = true
    idle = true
  '';
}
