class_name Crystals
## One identity per pigment. Combat, the atlas and the two sockets share this order.
enum Hue { EMBER, BRONZE, TIDE, DREAM }
const EMPTY := -1
# The four hues still index weapons, landmarks and the original titans.
# These two are inventory items, never indices into those tables.
const MONO := 4
const PRISM := 5
# Fifth entry in the encounter titles, separate from the crystal inventory.
const UNSEEN := 4
const ALL := [Hue.EMBER, Hue.BRONZE, Hue.TIDE, Hue.DREAM]
const NAMES := ["赤燼", "日金", "潮青", "暮紫"]
const PALETTES := ["ember", "bronze", "tide", "dream"]
const WEAPONS := ["焰刃", "鳴槍", "潮輪", "星陣"]
const STEPS := ["燃步", "連閃", "浮沫", "回影"]
const CUTS := [
	"三連斬，重斬放出劍氣",
	"向前突刺，貫穿直線",
	"擲出飛輪，去回皆可命中",
	"短暫蓄勢後震擊四周",
]
const DODGES := [
	"衝刺後一秒內，下一擊自動蓄滿",
	"可接連衝刺兩次，再一起回復",
	"衝刺結束後，水膜延長無敵時間",
	"一秒內再按一次，瞬移回原位",
]
const TITLES := ["焚冠王", "叩日獸", "潛歌鰩", "織夢蛾", "藏色巨神・無相"]
const PLACES := ["初始之地", "墜鐘原", "回聲潟湖", "無眠花庭"]
const LORE := [
	"灰燼之下，古樹仍記得四季。",
	"熔金的鐘聲，曾為日出報時。",
	"沉沒的城，在潮汐裡歌唱。",
	"群星睡去，花庭落滿蝶粉。",
]
const PAIR := [
	["", "逐電斬", "沸霞刃", "返照刀"],
	["灼日槍", "", "破浪槍", "穿星槍"],
	["燎原輪", "奔雷輪", "", "雙影輪"],
	["燼星陣", "落雷陣", "月汐陣", ""],
]


static func style(weapon: int, step: int) -> String:
	if weapon == MONO:
		return "無色短刃"
	if weapon == EMPTY:
		return "褪色者"
	if step == EMPTY:
		return WEAPONS[weapon]
	return PAIR[weapon][step]
