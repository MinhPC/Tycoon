extends Node
## Kênh tín hiệu chung giữa logic và UI.

@warning_ignore_start("unused_signal")
signal money_changed(value: int)
signal gems_changed(value: int)
signal xp_changed(level: int, xp: int, xp_to_next: int)
signal level_up(level: int)
signal market_changed
signal cars_changed
signal car_sold(uid: String, price: int)
signal offer_received(uid: String)
signal repair_done(uid: String, part: String)
## Phát khi toàn bộ dữ liệu được nạp lại (mở game, xoá save).
signal state_loaded
signal quests_changed
signal app_resumed
## Môi giới vừa tự mua một xe.
signal staff_bought(uid: String)
## Việc chờ người chơi chốt vừa thay đổi.
signal inbox_changed
## Vừa trả tiền mặt bằng và lương.
signal costs_paid(amount: int)
## Quản lý, chi nhánh, đại lý, nhà máy hoặc hàng tồn vừa thay đổi.
signal business_changed
