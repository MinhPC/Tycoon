class_name MoneyFormat
## Hiển thị tiền rút gọn kiểu Việt Nam: 500k / 1,2 tr / 350 tr / 1,5 tỷ.

const UNITS: Array = [[1_000_000_000, " tỷ"], [1_000_000, " tr"], [1_000, "k"]]


static func short(value: int) -> String:
	var sign_text := "-" if value < 0 else ""
	var amount := absi(value)
	for unit: Array in UNITS:
		var size: int = unit[0]
		if amount >= size:
			# Làm tròn xuống để không bao giờ hiện nhiều tiền hơn thực có.
			@warning_ignore("integer_division")
			var tenths: int = amount * 10 / size
			@warning_ignore("integer_division")
			var whole: int = tenths / 10
			var decimal := tenths % 10
			var number := str(whole) if decimal == 0 else "%d,%d" % [whole, decimal]
			return sign_text + number + str(unit[1])
	return "%s%d đ" % [sign_text, amount]


## 85000 -> "85.000"
static func grouped(value: int) -> String:
	var digits := str(absi(value))
	var result := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += "."
		result += digits[i]
	return ("-" if value < 0 else "") + result


## 34 -> "34s", 125 -> "2:05"
static func duration(seconds: int) -> String:
	if seconds < 60:
		return "%ds" % seconds
	@warning_ignore("integer_division")
	return "%d:%02d" % [seconds / 60, seconds % 60]
