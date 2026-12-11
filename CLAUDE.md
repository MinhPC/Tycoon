# Salon Xe Cũ (Used Car Tycoon) — CLAUDE.md

## 0. Quyết định đã chốt (bản cuối)

- Engine: Godot 4 (GDScript), Android portrait, offline, chơi cá nhân
- Bối cảnh Việt Nam: xe Việt (Vios, Morning, i10, City, Accent, Ranger, Fortuner, Xpander, CX-5, Mazda3, Camry, Civic, VF e34, Mercedes C-Class, BMW 3…), tiền tệ **VNĐ**, hiển thị rút gọn (1,2 tr / 350 tr / 1,5 tỷ)
- Góc nhìn: **top-down 2D** cho MVP (không isometric)
- Hình ảnh: MVP chạy bằng placeholder; sau đó thay bằng bộ CC0 (Kenney.nl) hoặc tự vẽ; ghi nguồn trong `assets/CREDITS.md`
- Kim cương (premium): mua slot gara/trưng bày sớm, tăng tốc sửa xe tức thì, thưởng nhiệm vụ/thành tựu. Không bán bằng tiền thật
- **Game không có quảng cáo** (kể cả sau này). Làm mới chợ và nhận kim cương ở cửa hàng: **bấm miễn phí**
- **Không có tiền miễn phí** (chốt 2026-12-10): bỏ nút nhận tiền và nút "x2" offline; tiền chỉ đến từ kinh doanh và thưởng nhiệm vụ/thành tựu. Không có tiền thụ động khi vắng mặt; kim cương miễn phí 4 giờ một lần
- Tên game tạm: "Salon Xe Cũ" (đổi được trong `project.godot` và l10n)
- **Ngoài MVP:** sự kiện ngẫu nhiên, prestige/chi nhánh, độ xe (mods), cloud save, tiếng Anh

Game idle/tycoon trên Android: mua xe cũ, sửa chữa, độ, bán lại kiếm lời, mở rộng salon. Chơi cá nhân, offline, không cần server. Lấy cảm hứng từ thể loại "used car tycoon" nhưng toàn bộ tên, hình ảnh, âm thanh, nhân vật là do mình tự tạo (không dùng asset của game khác).

## 1. Tech stack

- **Godot 4.3+ (GDScript)**, renderer Mobile hoặc Compatibility (máy yếu chạy tốt)
- UI: Control nodes + Theme resource dùng chung (cartoon, bo góc, viền dày, màu tươi)
- Animation: `Tween`, `AnimationPlayer`, `GPUParticles2D`/`CPUParticles2D` (tiền bay, lấp lánh khi bán, khói khi sửa xe)
- Save: `FileAccess` + JSON tại `user://save.json` (có `schema_version`, ghi file tạm rồi đổi tên để tránh hỏng save)
- Dữ liệu tĩnh: JSON trong `res://data/` (cars, balance, quests, staff)
- Autoload (singleton): `GameState`, `SaveManager`, `Economy`, `EventBus`, `AudioManager`
- Export: Android (APK/AAB), portrait, 1080x1920 base, stretch mode `canvas_items`, aspect `expand`
- Ngôn ngữ UI: tiếng Việt, dùng `tr()` + file CSV dịch để thêm tiếng Anh sau
- Không quảng cáo, không IAP

## 2. Core loop

1. Xe cũ xuất hiện ở **Chợ xe / Bãi đấu giá** (làm mới theo thời gian hoặc bấm làm mới)
2. Người chơi **mua** xe (giá thấp hơn thị trường, mỗi xe có tình trạng ẩn)
3. Đưa xe vào **Gara**: kiểm tra → sửa → rửa → sơn (độ xe để giai đoạn sau; mỗi bước tốn tiền + thời gian)
4. Đưa xe lên **sàn trưng bày**; khách ghé xem và trả giá
5. **Bán** (hoặc chờ khách trả cao hơn) → nhận tiền → mua xe tốt hơn, nâng cấp salon
6. Tiền chảy vào mở khu vực, nhân viên, xe hiếm → vòng lặp

Cảm giác chính: mua rẻ bán đắt, thấy xe cũ nát biến thành xe đẹp (before/after), con số tăng đều, luôn có mục tiêu kế tiếp trong 1–2 phút.

## 3. Scene

| Scene | Nội dung |
|---|---|
| `main_salon.tscn` | Salon top-down 2D: sàn trưng bày, gara, văn phòng, bãi đỗ, đường. Khách và xe chạy qua lại. HUD: tiền, kim cương, cấp, danh tiếng |
| `market.tscn` | 3–6 xe đang rao: giá, năm, km, tình trạng sơ bộ (sao). Nút Mua / Xem kỹ (tốn phí kiểm định) |
| `garage.tscn` | Các slot sửa xe, thanh tiến trình, chọn hạng mục: động cơ, thân vỏ, nội thất, lốp, sơn (độ xe: giai đoạn sau) |
| `car_detail.tscn` | Ảnh xe, chỉ số, giá vốn, giá thị trường ước tính, lịch sử sửa, Niêm yết / Bán nhanh |
| `staff.tscn` | Thợ máy, thợ rửa xe, nhân viên bán hàng, môi giới: thuê, nâng cấp |
| `quests.tscn` | Nhiệm vụ ngày/tuần, thành tựu, thưởng |
| `settings.tscn` | Âm thanh, rung, xoá save, xuất/nhập save |
| `popup_offline.tscn` | "Khi bạn vắng mặt": tiền kiếm được |

Popup/màn hình đều là scene riêng, mở bằng `UIManager` (stack) kèm tween mở/đóng (scale + fade).

## 4. Mô hình dữ liệu

Dùng `Resource` (custom class) cho dữ liệu tĩnh, `Dictionary`/class có `to_dict()`/`from_dict()` cho dữ liệu lưu.

```gdscript
# car_model.gd  (extends Resource) — nạp từ data/cars.json
class_name CarModel
var id: String
var display_name: String
var brand: String
var tier: int            # 0 Bình dân, 1 Phổ thông, 2 Sedan, 3 SUV, 4 Bán tải, 5 Thể thao, 6 Sang, 7 Siêu xe, 8 Cổ điển
var base_price: int      # giá thị trường khi tình trạng 100%
var unlock_level: int
var sprite_path: String
var colors: Array[Color]

# car_instance.gd — xe cụ thể, lưu vào save
class_name CarInstance
var uid: String
var model_id: String
var year: int
var km: int
var engine: float; var body: float; var interior: float; var tires: float; var paint: float  # 0..1
var mods: Array[String]
var purchase_price: int
var repair_spent: int
var state: int           # IN_MARKET, IN_GARAGE, IN_SHOWROOM, SOLD
var hidden_defect: String
var defect_revealed: bool
```

`SaveData`: tiền, kim cương, cấp, kinh nghiệm, danh sách `CarInstance`, slot đã mở, nhân viên, nhiệm vụ, `last_exit_unix` (tính offline), `schema_version`.

Giao tiếp giữa các phần bằng signal qua `EventBus` (vd `money_changed`, `car_sold`, `repair_done`, `level_up`) — UI không gọi trực tiếp logic.

## 5. Công thức kinh tế (chỉnh trong `data/balance.json`)

- `condition = 0.4*engine + 0.25*body + 0.15*interior + 0.1*tires + 0.1*paint`
- Đơn vị tiền: VNĐ (`int`). `base_price` nhập theo giá xe cũ thực tế Việt Nam (vd Morning ~180 tr, Vios ~350 tr, Fortuner ~900 tr)
- `market = base_price * (0.35 + 0.65*condition) * age_factor * km_factor * (1 + mods_bonus)`
  - `age_factor = max(0.5, 1 - 0.03*tuổi_xe)`, `km_factor = max(0.6, 1 - km/500000)`
- Giá chợ rao: `market theo vẻ ngoài * randf_range(0.75, 0.98)`; `hidden_defect` không được trừ vào giá, chỉ lộ khi "Xem kỹ" hoặc sau khi mua
- Hết xe và không đủ vốn: vay ngân hàng (lãi 10%, trả 20% mỗi lần bán)
- Chi phí sửa 1 hạng mục: `cost = base_price * 0.65 * trọng_số * (target - current) * age_factor * km_factor * repair_cost_ratio`; thời gian = `cost / tốc_độ_thợ`
  - `trọng_số` là hệ số của hạng mục trong công thức `condition`; `repair_cost_ratio = 0.7` (tiền sửa bằng 70% phần giá trị xe tăng thêm, nên sửa vẫn có lãi)
- Khách trả giá: `offer = market * randf_range(0.82, 1.12)`; nhân viên bán hàng nâng cận trên, danh tiếng tăng lượng khách
- Lãi kỳ vọng mỗi xe 10–35% sau sửa và độ; xe hiếm hoặc độ đúng xu hướng có thể tới 50%
- Offline tối đa 8 giờ: thợ/nhân viên vẫn xử lý, tính theo `Time.get_unix_time_from_system()` trừ `last_exit_unix`
- Mở rộng: chi phí tăng ~×2.2 mỗi bậc
- Kim cương: tăng tốc sửa xe = 1 kim cương / 10 phút còn lại; slot gara/trưng bày bổ sung mở bằng kim cương; nhiệm vụ ngày thưởng 1–5 kim cương
- Mọi số lớn dùng `int` (64-bit đủ dùng), hiển thị rút gọn 1,2K / 3,4M / 5,6B

## 5b. Sự kiện ngẫu nhiên (NGOÀI MVP, làm ở giai đoạn sau)

- Khách VIP: trả cao hơn 30% nhưng chỉ mua xe sang
- Xe dính nợ phí/thiếu giấy tờ: tốn thêm chi phí
- Xu hướng thị trường theo tuần: SUV hot, xe điện hot… ảnh hưởng giá
- "Xe bỏ quên" hiếm trong chợ: rẻ bất thường, hết nhanh

## 6. Tiến trình

- Cấp salon 1 → 50; mỗi cấp mở thêm slot gara, slot trưng bày, tier xe, nhân viên
- Khu vực mở dần: sân nhỏ → salon trong nhà → showroom 2 tầng → khu xe sang
- Bộ sưu tập: đủ model một dòng xe nhận thưởng
- Prestige (giai đoạn sau): mở chi nhánh thành phố khác, giữ bonus vĩnh viễn

### 6b. Chặng phát triển (đã chốt 2026-12-10)

1. **Bán dạo** (xong): chưa có gara, mua xe ở chợ là rao bán luôn ở bãi 2 chỗ; không sửa, không thuê người, không mặt bằng. Đủ 700 tr thì mở gara
2. **Gara + nhân viên** (đã có): sửa xe, thuê và nâng cấp nhân viên, trả mặt bằng và lương
3. **Quản lý**: quy mô đủ lớn thì nhân viên tự làm, người chơi chỉ duyệt đề xuất (mua xe, giá bán, nâng cấp)
4. **Mở rộng**: mở thêm gara/chi nhánh, hoặc kinh doanh xe mới (đại lý)
5. **Nhà máy ô tô**: nhiều tiền thì tự sản xuất xe

Cả 5 chặng đã làm. Huy hiệu góc trái trên HUD là danh xưng, bấm để mở màn Lộ trình.

- Quản lý (1,5 tỷ, cấp 10, đủ 3 loại nhân viên): trước đó nhân viên chỉ phụ, không tự làm, và lúc vắng mặt chỉ tính mặt bằng, không tính lương
- Có quản lý và đang mở game thì salon luôn đủ xe: thiếu xe so với chỗ trưng bày là môi giới mua bù sau `auto.restock_seconds`; lúc vắng mặt vẫn theo `auto.buy_cooldown_seconds`
- Chỉ gợi ý mở gara khi đủ giá mở cộng vốn mua xe (`garage.reserve`)
- Chi nhánh (8/20/45 tỷ): lãi theo giờ và bán nhanh kiểu xe hợp khu vực
- Đại lý xe mới (15 tỷ): tối đa 3 dòng, nhập lô 10 xe
- Nhà máy (150 tỷ, cần đại lý và 2 chi nhánh): tối đa 3 mẫu tự thiết kế; mỗi ngày một kiểu dáng được chuộng
- Đích: bán 500 xe của hãng mình → "Tập đoàn". Số liệu ở `data/balance.json`, logic ở `scripts/systems/business_system.gd`

## 7. UI/UX và "juice" (điểm làm game giống bản gốc)

- Portrait, một tay chơi được, nút to, viền dày, bo góc, đồ hoạ cartoon màu tươi
- Mọi nút: tween scale nhấn xuống/nảy lên, âm "tick"; mua/bán có rung (`Input.vibrate_handheld`)
- Số tiền bay lên "+$" (tween position + fade), đếm số chạy tăng dần ở HUD
- Sửa xe: thanh tiến trình + particle khói/tia lửa, kết thúc có hiệu ứng lấp lánh before/after
- Bán xe: xe chạy ra khỏi sàn, confetti tiền, âm thanh tiền
- Phóng to/thu nhỏ xe ở màn chi tiết bằng tween nhẹ, xe "thở" (scale idle)
- Luôn có gợi ý "việc tiếp theo" (mũi tên nhấp nháy tới nút nên bấm)
- Tutorial 5 bước đầu, dẫn từng nút một

## 7b. Bố cục UI bám sát game tham chiếu (chơi cá nhân, không public)

Bám theo ảnh chụp màn hình tham chiếu về **bố cục, luồng và cảm giác**; phần hình vẽ vẫn tự tạo/CC0.

- **Thanh HUD trên cùng, một hàng ngang:** huy hiệu VIP (trái) → ngôi sao cấp + % tiến độ cấp → tiền (icon xấp tiền, số) → kim cương (icon, số, nút "+") → nút bánh răng cài đặt (phải)
- Mỗi ô HUD là viên thuốc (pill) tối, bo tròn, chữ trắng đậm có viền, nút "+" vàng/xanh bo tròn
- Nút "+" cạnh kim cương mở thẳng cửa hàng (ở bản cá nhân: nhận miễn phí); ô tiền không có nút "+"
- Nền salon sáng, màu bão hoà (cam, vàng, xanh lá, xám đường), bóng đổ mềm dưới xe
- Nhân vật tỉ lệ người thật (không chibi), có viền, khách đi bộ trong salon, bong bóng biểu tượng "$" bay trên xe đã sẵn sàng bán
- Biểu tượng "$" trong bong bóng hình giọt nước/ghim bản đồ nổi trên xe để chạm thu tiền
- Khu vực chưa mở bị che bởi mây/sương trắng; chạm vào hiện giá mở khoá
- Nút hành động chính lớn, màu vàng/cam có viền đậm, bóng nổi, nhấn là lún xuống
- Có nhãn "Ngoài MVP" các thứ phức tạp; tuyệt đối không nhúng icon, logo hay nhân vật có sẵn của game gốc

## 8. Asset

- Giai đoạn đầu: placeholder (top-down, nhìn từ trên xuống) (ColorRect/hình khối màu + tên xe) để chạy được ngay
- Sprite xe: một ảnh góc 3/4 cho mỗi model, **một sprite xám + shader tint** để đổi màu sơn (`CanvasItem` shader)
- Tự vẽ hoặc dùng bộ CC0 (Kenney.nl); ghi nguồn trong `assets/CREDITS.md`
- Font có hỗ trợ tiếng Việt đầy đủ dấu (kiểm tra trước khi chốt)
- Tuyệt đối không dùng hình/biểu tượng/tên của game gốc

## 9. Cấu trúc project

```
project.godot
autoload/
  game_state.gd  save_manager.gd  economy.gd  event_bus.gd  audio_manager.gd  ui_manager.gd
data/
  cars.json  balance.json  quests.json  staff.json
scenes/
  main_salon.tscn  market.tscn  garage.tscn  car_detail.tscn  staff.tscn  quests.tscn  settings.tscn
  components/      # car_card.tscn, money_label.tscn, progress_bar.tscn, floating_text.tscn
scripts/
  models/          # car_model.gd, car_instance.gd, save_data.gd
  systems/         # market_generator.gd, repair_system.gd, customer_system.gd, offline_calc.gd
  ui/
assets/
  images/ audio/ fonts/ shaders/ themes/main_theme.tres
translations/ strings.csv
tests/             # test công thức giá/offline/save migrate (GUT hoặc script chạy bằng --headless)
export_presets.cfg
```

## 10. Lộ trình

**MVP:**
1. Khung project, theme UI chung, autoload, HUD tiền, save/load
2. 15 model xe Việt Nam (VNĐ), sinh xe ngẫu nhiên, Chợ xe + Mua
3. Gara: sửa từng hạng mục có thời gian, before/after
4. Trưng bày + khách trả giá + Bán
5. Cấp salon, mở khoá slot/tier đầu
6. Offline earnings, nhiệm vụ ngày cơ bản, juice cơ bản (tween, floating text, particle)

**Giai đoạn 2:** nhân viên, thành tựu, âm thanh, thay placeholder bằng asset thật, tối ưu máy yếu. Sau đó mới tới độ xe, sự kiện ngẫu nhiên, xu hướng thị trường.

**Giai đoạn 3 (tuỳ chọn):** prestige/chi nhánh, tiếng Anh, cloud save.

## 11. Quy ước khi code

- Công thức kinh tế nằm trong `Economy`/`systems/` thuần logic, không đụng tới node UI, có test
- Mọi số cân bằng đọc từ JSON, không hard-code
- Dùng static typing trong GDScript (`var x: int`, `func f() -> void`)
- UI chỉ nghe signal từ `EventBus`, không sửa `GameState` trực tiếp mà qua hàm của `Economy`/system
- Save có `schema_version`, đổi cấu trúc phải có hàm migrate; luôn ghi file tạm rồi rename
- Tự động lưu mỗi 30 giây và khi `NOTIFICATION_APPLICATION_PAUSED` / thoát app
- Comment và tên hiển thị tiếng Việt; tên biến/hàm/class tiếng Anh
- Kiểm tra chạy được bằng `godot --headless --check-only` và chạy test trước khi báo xong mỗi mốc
- Giữ APK nhẹ (<50MB), nén texture phù hợp Android (ETC2/ASTC)
