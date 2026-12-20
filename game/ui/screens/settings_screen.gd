extends Control
## Tohirgoo (UI v2): dvv, kamer, profile, sink, bagsh, Credits (CC BY 3.0 shaardlaga).

const S := preload("res://ui/theme/ui_style.gd")

var main: Node
var args := {}


func _ready() -> void:
	if main:
		main.set_top("Тохиргоо", "Энгийн, ойлгомжтой", func(): main.show_screen("world3d"))
	var h := UIB.hbox(16)
	add_child(UIB.full(h))
	var left := UIB.panel("Glass")
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIB.vbox(12)
	left.add_child(v)
	v.add_child(UIB.label("ЕРӨНХИЙ", "Overline"))
	# dvv: Master bus
	var snd := UIB.hbox(12)
	snd.add_child(UIB.icon("lucide/volume-2", 24, S.IVORY))
	var sl := UIB.label("Дуу", "Body")
	sl.custom_minimum_size.x = 140
	snd.add_child(sl)
	var vol := HSlider.new()
	vol.name = "Volume"
	vol.min_value = 0
	vol.max_value = 1
	vol.step = 0.05
	vol.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol.value_changed.connect(func(x): AudioServer.set_bus_volume_db(0, linear_to_db(maxf(x, 0.001))))
	snd.add_child(vol)
	v.add_child(snd)
	# grafikiin chanar: gatsval "Хөнгөн"
	var gr := UIB.hbox(8)
	gr.name = "Graphics"
	var gl := UIB.label("График", "Body")
	gl.custom_minimum_size.x = 140
	gr.add_child(gl)
	var labels := {"auto": "Авто", "low": "Хөнгөн", "high": "Сайхан"}
	var btns := {}
	for m in Graphics.MODES:
		var gb := UIB.button(labels[m], "Tab")
		gb.name = m
		gb.toggle_mode = true
		gb.button_pressed = Graphics.mode() == m
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gb.pressed.connect(func():
			Graphics.set_mode(m)
			for k in btns: btns[k].button_pressed = k == m
			Graphics.apply_viewport(get_viewport())
			main.toast("График: %s. Арал руу буцахад бүрэн хэрэгжинэ." % ("утсанд хөнгөн" if m == "auto" else labels[m])))
		btns[m] = gb
		gr.add_child(gb)
	v.add_child(gr)
	v.add_child(UIB.label("Гацвал «Хөнгөн»-ийг сонго: сүүдэргүй, бага нягтралтай, утас халахгүй.", "Caption", true))
	v.add_child(UIB.rule(S.LINE))
	v.add_child(UIB.label("СУРАГЧ", "Overline"))
	for it in [["gi/wizard-face", "Сурагч солих", func(): main.show_screen("profile")],
			["lucide/refresh-cw", "Одоо синк хийх · " + main.sync_text(), func(): SyncManager.try_sync(); main.toast(main.sync_text())],
			["gi/spell-book", "Танилцуулгыг дахин үзэх", func(): var it := IntroStory.new(); it.replay = true; main.add_child(it)],
			["gi/teacher", "Багшаар нэвтрэх (вэб)", func(): OS.shell_open(main.TEACHER_WEB_URL)]]:
		var b := UIB.button(it[1], "Ghost", it[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(it[2])
		v.add_child(b)
	v.add_child(UIB.spacer())
	v.add_child(UIB.label("Хүүхдийн хувийн мэдээлэл утсанд хадгалагдана. Худалдан авалт, зар байхгүй.", "Caption", true))
	h.add_child(left)
	# Credits
	var right := UIB.panel("Glass")
	right.name = "Credits"
	right.custom_minimum_size = Vector2(500, 0)
	var rv := UIB.vbox(8)
	right.add_child(rv)
	rv.add_child(UIB.label("CREDITS", "Overline"))
	rv.add_child(UIB.label("Ашигласан үнэгүй материал", "H2"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)
	var cv := UIB.vbox(6)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(cv)
	for t in [
		"Icons: game-icons.net — Lorc, Delapouite, Skoll (CC BY 3.0)",
		"Icons: Lucide (ISC)",
		"Fonts: Inter, Cormorant Garamond (SIL OFL 1.1)",
		"3D: KayKit Adventurers, Hexagon, City/Furniture — Kay Lousberg (CC0)",
		"3D: Kenney (CC0)",
		"Lab models: Mint (CC0); Bunsen Burner — vinish.dev (CC BY 4.0)",
		"Akademi: Gothic-Like Structures — Loafbrr (CC0); Royal Court, Arcane Academy, Reading Lectern — 3DAssets.dev (CC0)",
		"Akademi: Fantasy Props MegaKit — Quaternius (CC0); Ornate Column — Stuffin3D (CC0); Tall Glass Display Case — tevy.dev (CC0)",
		"Akademi: Telescope, Mongolian Man in Deel — Mint (CC0); Solar System Mobile — Innerscene (CC0)",
		"Akademi: Tiered Fountain, Tuscan Column — vinish.dev (CC BY 4.0)",
		"\"Ancient Token, Mongolian Ancient Token\" — Enkhjargal, Sketchfab (CC BY 4.0, oorchilson)",
		"\"Jeweled antique Mongolian silver teapot\" — David Antalek, Sketchfab (CC BY 4.0, oorchilson)",
		"Sounds: Kenney Interface & Impact Sounds (CC0)",
	]:
		var l := UIB.label("• " + t, "Caption", true)
		l.add_theme_color_override("font_color", S.IVORY)
		cv.add_child(l)
	cv.add_child(UIB.label("Дэлгэрэнгүй: assets/ui/CREDITS.md, assets/lab/CREDITS.md", "Caption", true))
	h.add_child(right)
