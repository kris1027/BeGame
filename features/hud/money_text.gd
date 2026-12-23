class_name MoneyText
extends RefCounted
## Writes money the Polish way: `1 250 zł`. No grosze.

## Keeps the amount and its currency on one line.
const NO_BREAK_SPACE := "\u00a0"
const CURRENCY := "zł"
const GROUP_SIZE := 3


## `amount` (0 or more) in groups of three digits, followed by the currency.
static func format(amount: int) -> String:
	var digits := str(amount)
	var groups := PackedStringArray()
	while digits.length() > GROUP_SIZE:
		groups.insert(0, digits.right(GROUP_SIZE))
		digits = digits.left(-GROUP_SIZE)
	groups.insert(0, digits)
	groups.append(CURRENCY)
	return NO_BREAK_SPACE.join(groups)
