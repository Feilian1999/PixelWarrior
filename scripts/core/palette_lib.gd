class_name PaletteLib
## Palette-swap materials and the handful of raw palette colors used by code-drawn VFX/UI.

const SHADER := preload("res://shaders/palette_swap.gdshader")
const PALETTES := {
	"red": preload("res://assets/palettes/red_anger.png"),
	"yellow": preload("res://assets/palettes/yellow_freedom.png"),
	"ruins": preload("res://assets/palettes/ruins.png"),
}

const INK := Color("0d0b10")
const SHADOW := Color("1c1a24")
const DIM := Color("4a4250")
const WHITE := Color("f2ece6")
const RED := Color("e0402a")
const RED_DARK := Color("6e1418")
const RED_HOT := Color("ff7a3a")
const FIRE := Color("ffc45a")
const YELLOW := Color("ffe05a")
const YELLOW_DEEP := Color("a8801e")
const ENEMY_GLOW := Color("c04a7a")
const ENEMY_DARK := Color("6a2a4a")
const STONE_LIGHT := Color("cfcde0")

## Main / highlight color of each player color theme.
const THEME := {
	"red": [RED, RED_HOT],
	"yellow": [YELLOW_DEEP, YELLOW],
}


static func make(palette: String, follow_world := false, restore := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("palette", PALETTES[palette])
	m.set_shader_parameter("follow_world", follow_world)
	m.set_shader_parameter("color_restore", restore)
	return m
