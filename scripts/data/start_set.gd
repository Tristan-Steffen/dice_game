class_name StartSet
## Die STARTSÄTZE der gleichnamigen Aufwertung (docs/plan_aufwertungskarten_prestige.md, 2.5): Würfel des ersten Blocks samt Nachteil.

const NORMAL := "normal"
const ONES := "ones"
const EVEN := "even"
const RUBY := "ruby"

## faces = Augen jedes Würfels in Block 1; ruby = jede 6 trägt Rubin I; money ersetzt das Startgeld (-1 = bleibt).
const CATALOG := {
	NORMAL: {"name": "Normal", "text": "Die üblichen Würfel.", "faces": [1, 2, 3, 4, 5, 6], "ruby": false, "money": -1, "projectors": 0},
	ONES: {"name": "Einser", "text": "Block 1 trägt 1, 1, 2, 3, 4, 5. Du beginnst mit $10.", "faces": [1, 1, 2, 3, 4, 5], "ruby": false,
		"money": 10, "projectors": 0},
	EVEN: {"name": "Gerade", "text": "Block 1 trägt 2, 2, 4, 4, 6, 6. Ein Projektor weniger.", "faces": [2, 2, 4, 4, 6, 6], "ruby": false,
		"money": -1, "projectors": -1},
	RUBY: {"name": "Rubin", "text": "Jede 6 in Block 1 trägt Rubin I. Ein Projektor weniger.", "faces": [1, 2, 3, 4, 5, 6], "ruby": true,
		"money": -1, "projectors": -1},
}

static func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(CATALOG.keys())
	return out
