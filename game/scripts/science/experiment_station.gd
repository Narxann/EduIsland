extends Interactable
## Tuurshiltiin tseg (station). Toglogch oirtohod tsagirag gereltene, [E] prompt garna.
## E darahad world3d_screen deer station-ii karta (dugaar, zorilgo, alham) neegdene.
## Station-ii dugaar, garchig, alham ni content/world3d/stations.json-oos irne (station_id-aar).

signal station_used(station_id: String)

@export var station_id := "station"
@export var station_title := "Туршилт"
@export_multiline var task_text := ""

@onready var prompt_label: Label3D = $Prompt
@onready var info: Label3D = $Info
@onready var ring: MeshInstance3D = $Ring

var t := 0.0
var number := 0
var ready_status := true


func _ready() -> void:
	super._ready()
	pick_priority = 1
	prompt_label.visible = false
	info.visible = false   # tailbar odoo delgetsiin karta deer garna (jijig Label3D-g hereglehgvi)
	var meta := StationInfo.get_info(station_id)
	if not meta.is_empty():
		number = int(meta.get("number", 0))
		station_title = meta.get("title", station_title)
		task_text = meta.get("objective", task_text)
		ready_status = meta.get("status", "ready") == "ready"
	prompt_label.text = ("%d · %s" % [number, station_title]) if number > 0 else station_title
	# review: oiroos tom garchig HUD-tai davhtsaj bsan. Oirhon uyd tovch deer ner ni garna,
	# tiimees 3D garchigiig jijigruulj, kamer 3.5 m-ees oir bol alga bolgono.
	prompt_label.font_size = 44
	prompt_label.outline_size = 12
	prompt_label.visibility_range_begin = 3.5
	prompt_label.visibility_range_begin_margin = 1.0
	prompt_label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _on_player_near(_near: bool) -> void:
	# review: oirhon uyd station-ii ner HUD tovch deer garch baigaa. 3D garchig ni
	# hanan deerh sambartai davhtsaj bsan tul nuuj orhiv
	prompt_label.visible = false


func prompt_text(_player: Node) -> String:
	# garchigiig ni hamt bichne - oirhon 2 station baival huuhed alinh ni gedgiig medne
	if number <= 0:
		return "Нээх"
	if not ready_status:
		return "Станц %d · %s (удахгүй)" % [number, station_title]
	return "Станц %d · %s" % [number, station_title]


func interact(player: Node) -> void:
	station_used.emit(station_id)
	used.emit(player)


func _process(delta: float) -> void:
	# tsagirag udaan ergej anivchina - ene gazar interactive gedgiig haruulna
	t += delta
	ring.rotate_y(delta * 0.6)
	var s := 1.0 + sin(t * 2.0) * 0.04
	if player_inside:
		s *= 1.15
	ring.scale = Vector3(s, 1, s)
