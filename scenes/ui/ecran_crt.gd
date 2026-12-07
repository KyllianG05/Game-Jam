extends CanvasLayer
## Applique le shader de corruption sur tout l'écran.
## Plus la batterie baisse, plus l'écran se dégrade. Les pouvoirs font des pics.

@onready var rect: ColorRect = $Rect


func _process(_delta: float) -> void:
	var usure := clampf((50.0 - GameState.batterie) / 50.0, 0.0, 1.0) * 0.7
	var intensite := maxf(usure, GameState.flash_glitch)
	(rect.material as ShaderMaterial).set_shader_parameter("intensite", intensite)
