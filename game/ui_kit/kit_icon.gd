class_name KitIcon
extends TextureRect
## Icon-uud: jijig SVG-ees runtime-d raster hiine (ThorVG). Faile nemehgvi, ongiig ni solij bolno.
## Neg udaa vvsgesen texture-iig cache-d hadgalna (dahin dahin raster hiihgvi).

static var _cache := {}

# 48x48 viewBox. "C" = icon-ii ongo, "W" = tsagaan (dotor talyn detail)
const SVG := {
	"map": "<path d='M6 12l11-4 14 4 11-4v28l-11 4-14-4-11 4z' fill='C'/><path d='M17 8v28M31 12v28' stroke='W' stroke-width='3' opacity='.55'/><circle cx='24' cy='22' r='4' fill='W'/>",
	"book": "<path d='M8 10c6-2 11-1 16 3 5-4 10-5 16-3v28c-6-2-11-1-16 3-5-4-10-5-16-3z' fill='C'/><path d='M24 13v28' stroke='W' stroke-width='3'/><path d='M13 18h6M13 24h6M29 18h6M29 24h6' stroke='W' stroke-width='2.5' stroke-linecap='round' opacity='.7'/>",
	"hat": "<path d='M26 5c-6 6-10 17-12 27h20c-1-8-1-14 3-19-4 1-7 0-11-8z' fill='C'/><ellipse cx='24' cy='34' rx='19' ry='6' fill='C'/><path d='M15 29h19' stroke='W' stroke-width='3' stroke-linecap='round'/><path d='M31 15l2 3 3-1-2 3 2 2-3 0-1 3-1-3h-3l2-2z' fill='W'/>",
	"bag": "<path d='M10 16h28l-2 25H12z' fill='C'/><path d='M17 18v-5a7 7 0 0 1 14 0v5' fill='none' stroke='C' stroke-width='4' stroke-linecap='round'/><circle cx='24' cy='28' r='4' fill='W'/>",
	"bell": "<path d='M24 6c-7 0-11 6-11 13v8l-4 6h30l-4-6v-8c0-7-4-13-11-13z' fill='C'/><circle cx='24' cy='38' r='4' fill='C'/>",
	"menu": "<path d='M10 14h28M10 24h28M10 34h28' stroke='C' stroke-width='5' stroke-linecap='round'/>",
	"coin": "<circle cx='24' cy='24' r='18' fill='#e8a317'/><circle cx='24' cy='22' r='16' fill='C'/><path d='M24 13v18M19 17h8a3 3 0 0 1 0 6h-6a3 3 0 0 0 0 6h8' stroke='W' stroke-width='3' fill='none' stroke-linecap='round'/>",
	"spark": "<path d='M24 4c2 9 5 12 14 14-9 2-12 5-14 14-2-9-5-12-14-14 9-2 12-5 14-14z' fill='C'/><circle cx='37' cy='36' r='4' fill='C'/><circle cx='11' cy='38' r='3' fill='C'/>",
	"star": "<path d='M24 4l6 13 14 2-10 10 3 14-13-7-13 7 3-14L4 19l14-2z' fill='C' stroke='C' stroke-width='2' stroke-linejoin='round'/>",
	"lock": "<rect x='10' y='21' width='28' height='21' rx='6' fill='C'/><path d='M16 21v-6a8 8 0 0 1 16 0v6' fill='none' stroke='C' stroke-width='5'/><circle cx='24' cy='31' r='3.5' fill='W'/>",
	"check": "<circle cx='24' cy='24' r='19' fill='C'/><path d='M15 24l6 6 12-13' fill='none' stroke='W' stroke-width='5' stroke-linecap='round' stroke-linejoin='round'/>",
	"bolt": "<path d='M27 4L10 27h12l-3 17 19-25H26z' fill='C' stroke='C' stroke-width='2' stroke-linejoin='round'/>",
	"ruler": "<path d='M6 34L34 6l8 8-28 28z' fill='C'/><path d='M14 26l3 3M19 21l4 4M24 16l3 3M29 11l4 4' stroke='W' stroke-width='3' stroke-linecap='round'/>",
	"flask": "<path d='M19 6h10M21 6v12L9 38a3 3 0 0 0 3 4h24a3 3 0 0 0 3-4L27 18V6' fill='C' stroke='C' stroke-width='3' stroke-linejoin='round'/><path d='M14 32h20' stroke='W' stroke-width='3' stroke-linecap='round' opacity='.7'/><circle cx='21' cy='37' r='2' fill='W'/><circle cx='28' cy='36' r='1.5' fill='W'/>",
	"compass": "<circle cx='24' cy='24' r='19' fill='C'/><path d='M31 17l-4 10-10 4 4-10z' fill='W'/><circle cx='24' cy='24' r='2.5' fill='C'/>",
	"play": "<path d='M16 10l22 14-22 14z' fill='C' stroke='C' stroke-width='4' stroke-linejoin='round'/>",
	"bulb": "<path d='M24 5a13 13 0 0 0-8 23c2 2 3 4 3 7h10c0-3 1-5 3-7A13 13 0 0 0 24 5z' fill='C'/><path d='M19 39h10M21 43h6' stroke='C' stroke-width='3.5' stroke-linecap='round'/><path d='M20 18a5 5 0 0 1 5-5' stroke='W' stroke-width='3' fill='none' stroke-linecap='round'/>",
	"hand": "<path d='M16 24V12a3 3 0 0 1 6 0v10V9a3 3 0 0 1 6 0v13V11a3 3 0 0 1 6 0v17c0 9-5 15-12 15-5 0-8-3-11-8l-5-8a3 3 0 0 1 5-3z' fill='C'/>",
	"gear": "<path d='M21 5h6l1 5 4 2 5-3 4 4-3 5 2 4 5 1v6l-5 1-2 4 3 5-4 4-5-3-4 2-1 5h-6l-1-5-4-2-5 3-4-4 3-5-2-4-5-1v-6l5-1 2-4-3-5 4-4 5 3 4-2z' fill='C'/><circle cx='24' cy='24' r='6' fill='W'/>",
	"user": "<circle cx='24' cy='16' r='9' fill='C'/><path d='M7 42c2-10 9-14 17-14s15 4 17 14z' fill='C'/>",
	"trophy": "<path d='M14 6h20v10a10 10 0 0 1-20 0z' fill='C'/><path d='M14 10H7c0 7 3 10 8 10M34 10h7c0 7-3 10-8 10' fill='none' stroke='C' stroke-width='3.5'/><path d='M21 26h6v8h-6zM14 36h20v6H14z' fill='C'/>",
	"close": "<path d='M13 13l22 22M35 13L13 35' stroke='C' stroke-width='6' stroke-linecap='round'/>",
	"back": "<path d='M29 9L14 24l15 15' fill='none' stroke='C' stroke-width='6' stroke-linecap='round' stroke-linejoin='round'/>",
	"pin": "<path d='M24 44S9 29 9 19a15 15 0 0 1 30 0c0 10-15 25-15 25z' fill='C'/><circle cx='24' cy='19' r='6' fill='W'/>",
	"cloak": "<path d='M16 8h16l3 6-3 1 8 27H8l8-27-3-1z' fill='C'/><path d='M20 8l4 7 4-7' fill='W' opacity='.8'/>",
	"glove": "<path d='M14 42V22l-4-6a3 3 0 0 1 5-3l3 4V9a3 3 0 0 1 6 0v10V7a3 3 0 0 1 6 0v12V10a3 3 0 0 1 6 0v22c0 6-3 10-8 10z' fill='C'/><path d='M14 36h20' stroke='W' stroke-width='3' opacity='.7'/>",
	"wand": "<path d='M10 40l20-20' stroke='C' stroke-width='5' stroke-linecap='round'/><path d='M34 6l2 5 5 1-4 3 1 5-4-3-5 2 2-5-3-4h5z' fill='C'/>",
	"wifi_off": "<path d='M8 18c9-8 23-8 32 0M14 25c6-5 14-5 20 0M20 32c2-2 6-2 8 0' fill='none' stroke='C' stroke-width='4' stroke-linecap='round'/><circle cx='24' cy='38' r='3' fill='C'/><path d='M8 8l32 32' stroke='C' stroke-width='4' stroke-linecap='round'/>",
	"eye": "<path d='M4 24s7-13 20-13 20 13 20 13-7 13-20 13S4 24 4 24z' fill='C'/><circle cx='24' cy='24' r='7' fill='W'/><circle cx='24' cy='24' r='3' fill='C'/>",
	"up": "<path d='M24 8L8 26h10v14h12V26h10z' fill='C' stroke='C' stroke-width='3' stroke-linejoin='round'/>",
	"thermo": "<path d='M19 8a5 5 0 0 1 10 0v20a9 9 0 1 1-10 0z' fill='C'/><circle cx='24' cy='35' r='4.5' fill='W'/><path d='M24 14v18' stroke='W' stroke-width='3' stroke-linecap='round'/>",
	"sync": "<path d='M38 22a14 14 0 0 0-26-6M10 26a14 14 0 0 0 26 6' fill='none' stroke='C' stroke-width='4.5' stroke-linecap='round'/><path d='M12 7v9h9M36 41v-9h-9' fill='none' stroke='C' stroke-width='4.5' stroke-linecap='round' stroke-linejoin='round'/>",
}


static func tex(name: String, px: int, col: Color) -> Texture2D:
	var key := "%s_%d_%s" % [name, px, col.to_html()]
	if _cache.has(key):
		return _cache[key]
	var body: String = SVG.get(name, SVG["star"])
	# tsagaan icon deer dotorh detail-iig baraan bolgono (ugvi bol haragdahgvi)
	var detail := "#ffffff" if col.get_luminance() < 0.8 else "#2581d6"
	body = body.replace("'C'", "'#%s'" % col.to_html(false)).replace("'W'", "'%s'" % detail)
	if col.a < 1.0:
		body = "<g opacity='%.2f'>%s</g>" % [col.a, body]
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 48 48' width='48' height='48'>%s</svg>" % body
	var img := Image.new()
	img.load_svg_from_string(svg, px / 48.0)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func make(name: String, px := 40, col := Kit.INK) -> KitIcon:
	var r := KitIcon.new()
	r.texture = tex(name, px, col)
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func to_texture() -> Texture2D:
	return texture
