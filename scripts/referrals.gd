extends Node
## Local referral ledger. A match does not read this.
## A later server can upload the code, the redeemed code, and who used this one.

const SAVE_PATH := "user://referrals.json"
const CODE_LEN := 15

var redeemed: String = ""
var invited: Array = []


func _ready() -> void:
	_load()
	Profile.ensure_referral()


static func clean(raw: String) -> String:
	var out := ""
	for i in raw.length():
		var ch := raw.substr(i, 1)
		if ch >= "0" and ch <= "9":
			out += ch
	return out.substr(0, CODE_LEN)


static func grouped(code: String) -> String:
	if code.length() != CODE_LEN:
		return code
	return "%s %s %s" % [code.substr(0, 5), code.substr(5, 5), code.substr(10, 5)]


func redeem(raw: String) -> String:
	if redeemed != "":
		return "A referral code is already saved on this device."
	var code := clean(raw)
	if code.length() != CODE_LEN:
		return "A referral code is 15 digits."
	if code == Profile.referral_code:
		return "That is your own code."
	redeemed = code
	_save()
	return ""


func modifiers() -> Dictionary:
	# Reserved for a later multiplayer pass. A match must not call this yet.
	return {"gold": 0.0, "xp": 0.0}


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	redeemed = clean(str(parsed.get("redeemed", "")))
	if redeemed.length() != CODE_LEN:
		redeemed = ""
	var stored = parsed.get("invited", [])
	if typeof(stored) == TYPE_ARRAY:
		invited = stored


func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"redeemed": redeemed, "invited": invited}))
