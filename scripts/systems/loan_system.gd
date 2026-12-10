class_name LoanSystem
## Vay ngân hàng khi hết vốn: không còn xe và không đủ tiền mua thì mới được vay,
## trả dần bằng một phần tiền mỗi lần bán xe.


static func can_borrow(data: SaveData, balance: Dictionary) -> bool:
	return data.cars.is_empty() and data.money < int(balance["loan"]["min_money"])


## Khoản vay gánh luôn nợ mặt bằng đang treo, nên tiền nhận về dùng được hết để mua xe.
static func borrow(data: SaveData, balance: Dictionary) -> bool:
	if not can_borrow(data, balance):
		return false
	var cfg: Dictionary = balance["loan"]
	var amount := int(cfg["amount"])
	data.loan += roundi((amount + data.debt) * (1.0 + float(cfg["interest"])))
	data.debt = 0
	data.money += amount
	return true


## Gọi sau khi tiền bán xe đã vào túi. Trả về số vừa trả.
static func repay(data: SaveData, price: int, balance: Dictionary) -> int:
	var due := roundi(price * float(balance["loan"]["repay_ratio"]))
	var paid := mini(mini(data.loan, due), data.money)
	data.money -= paid
	data.loan -= paid
	return paid
