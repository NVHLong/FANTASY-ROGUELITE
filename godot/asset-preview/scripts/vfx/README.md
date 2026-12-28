# VFX cho sân đấu Godot 4

Gọi sau khi node đã vào cây scene. Module tự gắn một node con, không cần autoload. Dùng Sprite2D hoặc AnimatedSprite2D làm node hình ảnh. Đặt chuyển động đi, dash và vị trí chân trên node cha vì module điều khiển position và rotation cục bộ của sprite. Đặt gốc sprite tại chân để xoay quanh chân.

```gdscript
const Motion = preload("res://scripts/vfx/unit_procedural_motion.gd")

# Trong _ready(), pha tính bằng radian, biên độ theo pixel của node cha.
Motion.apply_idle_breathe(sprite, 2.0, 1.6, 0.0, PI / 2)

# Gọi tại đầu F1 của mob_003. Hướng SW lấy đà sang phải.
Motion.play_windup_pullback(sprite, 8.0, 0.14)

# Khi bị đánh, hướng đẩy tính trong hệ tọa độ node cha.
Motion.play_hit_react(sprite, Vector2.RIGHT, null, 50)

# Khi boss chạm đất ở F3, truyền vị trí chân trong thế giới.
Motion.play_boss_slam_juice(camera, feet.global_position, shockwave, 9.0)
```

## API

- `apply_idle_breathe(node, amp_y, period, sway_rad, phase_offset)` dịch lên xuống theo sin, làm tròn pixel. Chu kỳ tính bằng giây. Dùng sway_rad = 0 để giữ nét pixel.
- `play_windup_pullback(node, offset_x, duration)` lùi rồi trở về trong tổng số giây duration. Đổi dấu offset_x để đảo chiều.
- `play_hit_react(node, knock_dir, flash_material, hitstop_ms)` ngắt lấy đà, giữ tư thế theo mili giây rồi giật 16 px và hồi trong 0,18 giây. Vector2.ZERO chỉ chớp. Chỉ tạm dừng chuyển động của module và speed_scale của AnimatedSprite2D. Nếu Sprite2D chạy bằng AnimationPlayer ngoài, bên điều khiển tự giữ frame. Không dừng toàn trận.
- `play_boss_slam_juice(camera, origin_pos, shockwave_node, shake_strength)` rung Camera2D theo pixel và phóng to, làm mờ vòng sóng trong 0,32 giây. Dùng một Node2D có hình vòng sóng sẵn, gốc ở tâm, cùng không gian thế giới. Vòng tự ẩn và phục hồi scale, alpha. Truyền null cho camera hoặc vòng để bỏ hiệu ứng đó.
- `stop(node)` hủy hiệu ứng, trả trạng thái gốc. Gọi trước khi tái sử dụng sprite ở vị trí cục bộ khác.

## Shader

Dùng lọc Nearest và tắt use_parent_material trên sprite. Truyền null để tự dùng `res://shaders/hit_flash_white.gdshader` hoặc truyền ShaderMaterial có uniform `flash_amount` từ 0 đến 1. Module tạo bản riêng khi trúng đòn và khôi phục material cũ khi kết thúc.

Gắn ShaderMaterial dùng `res://shaders/rune_core_pulse.gdshader` lên boss. Truyền chính material đó vào play_hit_react để giữ nhịp sáng trong lúc chớp. Chỉnh period (giây), phase_offset (radian), intensity, amber_core và cyan_runes. Shader chọn theo màu nên cả mắt và cổ ngữ cùng tông xanh đều sáng. Không lấy mẫu pixel lân cận.


## Strip hành động và KO

Dùng Sprite2D riêng cho hình ảnh. Tạm dừng AnimationPlayer ghi vào frame trong lúc module chạy.

```gdscript
const Actions = preload("res://scripts/vfx/unit_action_player.gd")
# Gọi trong hàm xử lý lượt
Actions.play_strip_action(unit, cfg, func(): return target.global_position, on_impact, on_done)
Actions.play_ko_sequence(unit, ko_cfg, true, on_done) # keep_corpse mặc định true
Actions.revive_unit(unit, idle_cfg, phase_offset)
```

- Hai callback sự kiện không nhận đối số. Truyền Callable() để bỏ qua. Đích toàn cục được lấy một lần. Dùng reach_px để chừa khoảng cách, dash_px để giới hạn bước hoặc bỏ callback đích khi đứng tại chỗ.
- Đọc `art/manifests/actions_manifest.json` từ repo khi chuẩn bị dữ liệu. Chỉ dùng trực tiếp cấu hình `ready`. Với `needs_processing`, tách nền và căn chân 2×2 thành strip RGBA trước rồi gán texture. Mục `pending` chưa có ảnh. Chiều cao HP/Intent bằng body_height_px nhân scale, kiểm tra lại các giá trị estimate khi có idle.
- cfg nhận texture (Texture2D hoặc res://), hframes, vframes, offset [x,y], scale, durations_ms hoặc fps. impact_frame tính từ 0, hitstop_ms cộng vào thời gian giữ frame va chạm. cfg.idle có thể truyền amp_y, period, sway_rad, phase_offset (radian). Module khôi phục hình gốc sau frame cuối.
- KO hủy callback của đòn đang chạy, khóa is_ko và giữ F4. keep_corpse=false ẩn sprite. ko_fade bật desat_amount, fade_alpha (1 là đục), flash_amount. Hồi sinh với {} để dùng lại sprite và material ban đầu hoặc truyền idle_cfg có texture.
- WebGL2 / gl_compatibility dùng canvas_item lấy COLOR trực tiếp, không đọc màn hình. Đóng gói các texture nạp động khi export web.

Kiểm thử tại thư mục project bằng `godot --headless --rendering-method gl_compatibility --script res://scripts/vfx/test_unit_action_player.gd`. Kiểm tra dòng KO TEST PASS.
