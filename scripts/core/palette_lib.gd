class_name PaletteLib
## Palette-swap materials and the handful of raw palette colors used by code-drawn VFX/UI.

const SHADER := preload("res://shaders/palette_swap.gdshader")
# Loaded on first use after Godot has imported PNGs, never at autoload parse time.
static var palettes := {}


static func strip(key: String) -> Texture2D:
	if not palettes.has(key):
		palettes[key] = load("res://assets/palettes/%s.png" % key)
	return palettes[key]


const INK := Color("0d0b10")
const SHADOW := Color("1c1a24")
const DIM := Color("4a4250")
const WHITE := Color("f2ece6")
const RED := Color("ff455c")
const RED_DARK := Color("6e1418")
const RED_HOT := Color("ff893d")
const FIRE := Color("ffc45a")
const YELLOW := Color("ffd84d")
const YELLOW_DEEP := Color("a8801e")
const ENEMY_GLOW := Color("e358ce")
const ENEMY_DARK := Color("6a2a4a")
const STONE_LIGHT := Color("cfcde0")

const SURF := Color("127990")
const JADE := Color("67efda")
const LILAC := Color("c89aff")
const SOOT := Color("15162c")
const SLATE := Color("343555")
const DUSK := Color("8489a8")
# Indexed by Crystals.Hue, then MONO (4) and PRISM (5). Crystals.UNSEEN is also 4
# but is a title index only: the final titan sets its pigment directly.
const LIGHT := [RED, YELLOW, JADE, LILAC, WHITE, Color("fff2b2")]
const DEEP := [Color("7c1838"), Color("80404a"), Color("104471"), Color("4b2576"), SOOT, Color("6b518f")]


static func tint(hue: int) -> Color:
	return LIGHT[hue] if hue >= 0 else STONE_LIGHT


static func shade(hue: int) -> Color:
	return DEEP[hue] if hue >= 0 else SLATE


static func make(palette: String, follow_world := false, restore := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("palette", strip(palette))
	m.set_shader_parameter("follow_world", follow_world)
	m.set_shader_parameter("color_restore", restore)
	return m
