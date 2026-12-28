# Dựng sa bàn cho Antigravity

Bản chuẩn duyệt bố cục là [Verdant Sanctum sát viền](../art/review/codex_staging/map4_qa/iso_pilot/rim_trial/rim_clean.png). So với [ảnh có đội hình](../art/review/codex_staging/map4_qa/iso_pilot/rim_trial/rim_party.png) ở cùng kích thước. Các tệp này là bản dựng thử, chưa được gắn vào Godot.

## Mặt sân và trục

- Dùng một mặt sân duy nhất. Bản chuẩn 1080×1920 đặt base_deck_stone 1024 vuông tại góc trên trái (-328, -57), rộng 1736, scale đều 1.6953125. Giữ nguyên neo nhân vật. Không ghép thêm đảo con.
- Đo theo hai mép sau của nền thực. Từ đỉnh gần (540,603) đi ra hai bên, mỗi 100 px ngang xuống khoảng 53 px. Đích ±27,8°. Giữ cạnh đứng thẳng, scale đồng đều, lọc Nearest. Đo đường đá, không đo dốc mái nhà hay thân cây.
- [Tọa độ chuẩn](../art/review/codex_staging/map4_qa/iso_pilot/rim_trial/trial_placement.json) dùng pixel màn hình, gốc trên trái, x,y là giữa đáy ảnh, width là bề rộng đã scale. Dùng đúng ảnh cùng phiên bản. Với Sprite2D centered, offset.y = -texture_height / 2 trước khi scale. Không nhân thêm 5 hay áp biến đổi deck lần hai.
- [Mã dựng thử](../art/review/codex_staging/map4_qa/iso_pilot/rim_trial/preview.py) là nguồn cho cây nhỏ, đường viền và bóng. Không thay bằng các tọa độ kitbash cũ. Nếu dùng ảnh nền đã ghép thì không vẽ lại trời hoặc prop.

## Lắp theo chân đế

1. Dựng khối chính theo địa danh. Làng dùng mái ngói và cổng, rừng dùng cây rễ lớn và nấm, phế tích dùng cột gãy và tường đổ, thánh địa dùng vòm rêu nhìn ra núi.
2. Đặt chân kiến trúc trên dải bó đá hai cạnh sau. Đo riêng hai chân cổng, để hở lối đi. Ghép tường tới trụ/cổng, chốt đầu ngoài bằng trụ hoặc đá rễ. Hình nền liền dải, chỉ để khoảng mở có chủ đích.
3. Kiểm tra đa giác tiếp đất trước khi thêm lá. Các đế không xuyên nhau. Cành có thể che mái theo chiều sâu nhưng thân phải mọc từ đất. Chim phải đậu đúng mặt trên. Không dùng bụi cây giấu khe hở.
4. Mở rộng cục bộ bề dày viền dưới phần đế nhô ra bằng chính vật liệu bó đá. Kiểm tra toàn bộ đáy và phần chịu lực, không chỉ một điểm neo. Không kéo giãn sân. Đặt bóng tiếp xúc bám sát chân, bóng nắng chếch xuống phải.
5. Xếp trời, núi xa, sân, bóng đạo cụ, cảnh sau, bóng nhân vật, nhân vật, rễ trước, HUD. Dây leo bám mép trên và rủ xuống mặt cắt. Giữ trống đường lao vào giữa sân.

## Duyệt từng cảnh

- [ ] So ảnh sạch, ảnh đủ đội hình và ảnh cận hai góc, cả 1080×1920 lẫn 540×960.
- [ ] Kiểm tra chân đế sau flip và scale, từng cặp không có diện tích giao. Không để chân lơ lửng, chồng tường, trùng cột, lọt trời, hay viền hồng.
- [ ] Kiểm tra cả lúc đánh và về vị trí. Không chạm HP, Intent, Mana, End Turn, Dock và Top Nav. Giữ ít nhất 80% mặt trụ rune thấy rõ.
- [ ] Kiểm tra bằng mắt hướng sáng và tỷ lệ vật liệu. Đạt góc trung vị không bảo đảm mọi đường cạnh khớp. Không tự ghi đè tài nguyên đang dùng.

## Thư viện dùng chung

- [Bảng tra 57 món](../art/review/codex_staging/iso_library/catalog.png) và [manifest](../art/review/codex_staging/iso_library/manifest.json). Ưu tiên PNG RGBA theo `texture`. Nếu dùng 12 sheet nền hồng, cắt `xywh` từ góc trên trái trong `sheets/<sheet>`, tách nền toàn ảnh kể cả lỗ vòm. Giữ nguyên padding.
- `pivot` là pixel cục bộ tính từ góc trên trái của ảnh đã cắt. Với Sprite2D centered, dùng offset = size / 2 − pivot. Gốc dây leo ở trên, chim bay ở giữa. Kiểm tra chân tường, cổng và mặt tiếp đất bằng mắt sau khi đặt. Hai hướng hàng rào đã xuất riêng, `flip_baked` cho biết ảnh đã được lật khi xuất.
- 28 món được chỉnh hình học, 5 món dùng nguyên bản duyệt sát viền. 24 món không có trục cứng cần chỉnh giữ dáng tự nhiên. Các số đo cạnh trong manifest chỉ hỗ trợ kiểm tra. Không dùng chúng để xoay toàn sprite.
- [Bốn icon kỹ năng](../art/review/codex_staging/skill_icons/skills.json) dùng khung bạc cho đòn thường và vàng cho kỹ năng. Dùng texture rời, đặt chữ và chi phí bằng UI. [Ảnh thử khung](../art/review/codex_staging/skill_icons/dock_preview.png) chỉ để đối chiếu.

## Quy tắc V2 cho sa bàn lắp ghép (`arena_v2/`)

Áp dụng bắt buộc cho mọi map staging mới tại `art/review/arena_v2/<map_name>/` (giữ nguyên `base_deck_stone` tại `(-328, -57)`, rộng `1736`, đỉnh sau `(540, 603)`, dốc `±27.8°`):

1. **(a) Backdrop Enclosure (Khung nền khép kín):** Dựng `3–5` khối cao (cây, mái nhà, tháp góc, cổng vòm) dọc mép ngoài phía sau hàng tường/rào để khung cảnh có chiều sâu, không để đảo trơ trọi giữa nền trống.
2. **(b) 3 vùng cấm che khuất:** Chừa trống tuyệt đối hộp bao `6` nhân vật, thanh HP và Intent badge mở rộng thêm **`+24 px`** mỗi chiều; không nhét prop kể chuyện (xe đẩy, rương, biển chỉ đường, vật nuôi) vào vị trí bị nhân vật che quá **`25%`** diện tích.
3. **(c) Gom cụm công năng (Functional Clustering):** Xếp prop thành cụm `2–3` món có ngữ cảnh (ví dụ: rương + thùng hàng + xe đẩy, hoặc cổng vòm + cặp chậu lửa đối xứng) thay vì rải lẻ tẻ.
4. **(d) Color Harmony (Hòa sắc vật liệu):** Đồng bộ nhiệt độ màu và độ sáng giữa các mảnh đá/tường/nền tiếp giáp bằng Color Match (ví dụ đồng bộ tông tro-hoàng hôn cho `ashen_ruins`) để không lệch tông vật liệu.
5. **(e) Seam Backing (Lót nền khe hở):** Luôn lót bụi cây, hàng rào lá, thân cây hoặc nhà gỗ phía sau các đoạn hàng rào gỗ hở nan để không lộ nền trời xuyên qua khe hở.
6. **(f) Sinh vật nổi bật (Critter Contrast):** Đặt chim (`sparrow_perch`), mèo (`cat_sleep_ginger`), sóc (`squirrel_sit`) trên bề mặt đá/cọc/cỏ sáng tương phản rõ, nhận diện tốt ngay ở khung thu nhỏ `540×960`.
