class_name IntroStory
extends Control
## Anh udaa togloomd orohod nomiin sanch togloomyg tailbarlana (4 kart).
## Profile bvrt neg udaa (avatar.intro_done). Algasah tovchtoi, Tohirgoonoos dahin vzne.
## Duussanii daraa "finished" signal -> world3d CoachTour (tovchnuudyn zaavar)-iig ehlvvlne.

signal finished

const S := preload("res://ui/theme/ui_style.gd")
const LIBRARIAN := "Rogue_Hooded"   # Akademiin nomiin sanchtai ijil dvr

var replay := false   # Tohirgoonoos dahin vzej baival intro_done-g oorchlohgvi
var i := 0
var cards: Array = []
var _title: Label
var _text: Label
var _count: Label
var _next: Button
var _dots: HBoxContainer
var _box: PanelContainer


static func should_show() -> bool:
	return not bool(GameState.avatar().get("intro_done", false))


## Kartuudyn tekst. Nomiin sanch "chi" gej naiyrsag handana.
static func make_cards() -> Array:
	var nick := str(GameState.profile().get("nickname", ""))
	return [
		["Сайн уу%s! Би Академийн номын санч." % ((", " + nick) if nick != "" else ""),
			"Эдгээр арлууд нэгэн цагт мэдлэгээр гэрэлтэж байсан. Одоо манан бүрхэж, станцууд унтарчээ. Физик, математикийн даалгавар бүрийг шийдэх тусам арлууд дахин сэргэнэ."],
		["Яаж тоглох вэ?",
			"Утсанд зүүн доод дугуйгаар, компьютерт W A S D товчоор алхана. Дэлгэцийг чирээд эргэн тойрноо хар. Станцад ойртоход «Станц нээх» товч гарна. Дээд талын «Очих» товч зорилго руу шууд хүргэнэ."],
		["Алдах зүгээр шүү",
			"Алдах бол суралцахын нэг хэсэг. 3 удаа алдвал зөвлөгөө гарна. Гацвал «Багшаас асуух» товчийг дар, багш чинь харна."],
		["Интернэтгүй ч тоглоно",
			"Тоглоом интернэтгүй ажиллана. Интернэтэд холбогдоход явц чинь багшид очно. Багш чинь даалгавар илгээж, чамд тусална. Бэлэн үү?"],
	]


func _ready() -> void:
	name = "IntroStory"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if cards.is_empty():
		cards = make_cards()
	# ar tal baraan (3D ertonts bvdeg haragdana)
	var dim := ColorRect.new()
	dim.color = Color(S.NAVY_DEEP, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_box = UIB.panel("Glass")
	_box.custom_minimum_size = Vector2(900, 400)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_box)
	var h := UIB.hbox(20)
	_box.add_child(h)

	# zuun: nomiin sanchiin 3D zurag (Akademid bgaatai ijil, nogoon nomrogtoi)
	var pv := CharPreview.new(LIBRARIAN)
	pv.custom_minimum_size = Vector2(300, 380)
	pv.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	CharPreview.apply_tints(pv.model, "", "#3f7a4a")
	h.add_child(pv)

	# baruun: yariany hoos
	var v := UIB.vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_count = UIB.label("", "Overline")
	v.add_child(_count)
	_title = UIB.label("", "H2", true)
	v.add_child(_title)
	_text = UIB.label("", "Body", true)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_dots = UIB.hbox(8)
	v.add_child(_dots)
	var row := UIB.hbox(10)
	var skip := UIB.button("Алгасах", "Tab")
	skip.name = "Skip"
	skip.pressed.connect(finish)
	row.add_child(skip)
	row.add_child(UIB.spacer())
	var back := UIB.button("Өмнөх", "Ghost", "lucide/chevron-left")
	back.name = "Back"
	back.pressed.connect(func(): if i > 0: i -= 1; _show())
	row.add_child(back)
	_next = UIB.button("Дараах", "Primary", "lucide/chevron-right")
	_next.name = "Next"
	_next.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next.pressed.connect(next)
	row.add_child(_next)
	v.add_child(row)
	_show()


func _show() -> void:
	_count.text = "НОМЫН САНЧ · %d / %d" % [i + 1, cards.size()]
	_title.text = cards[i][0]
	_text.text = cards[i][1]
	_next.text = "Эхэлцгээе" if i == cards.size() - 1 else "Дараах"
	(_box.find_child("Back", true, false) as Button).disabled = i == 0
	# yavtsyn tseg
	for c in _dots.get_children():
		c.queue_free()
	for k in cards.size():
		var d := Panel.new()
		d.custom_minimum_size = Vector2(26 if k == i else 10, 10)
		d.add_theme_stylebox_override("panel", S.flat(S.GOLD if k <= i else Color(S.IVORY, 0.25), 5))
		_dots.add_child(d)


func next() -> void:
	AudioManager.play("click", -10.0)
	i += 1
	if i >= cards.size():
		finish()
	else:
		_show()


func finish() -> void:
	if not replay:
		GameState.avatar()["intro_done"] = true
		SaveManager.save_profiles()
	finished.emit()
	queue_free()
