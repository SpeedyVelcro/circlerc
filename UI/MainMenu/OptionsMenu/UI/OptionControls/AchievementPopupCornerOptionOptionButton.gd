class_name _AchievementPopupCornerOptionOptionButton
extends OptionOptionButton


# Override
func _pre_populate() -> void:
	add_item("Top Left", _AchievementOverlay.SceneCorner.TOP_LEFT)
	add_item("Top Right", _AchievementOverlay.SceneCorner.TOP_RIGHT)
	add_item("Bottom Left", _AchievementOverlay.SceneCorner.BOTTOM_LEFT)
	add_item("Bottom Right", _AchievementOverlay.SceneCorner.BOTTOM_RIGHT)
