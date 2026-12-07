class_name FocusHelper
extends RefCounted
## Gamepad & keyboard focus helper for menus, popups, and modal screens.


static func grab_first_focusable(root: Node) -> bool:
	if root == null or DisplayServer.get_name() == "headless":
		return false
	var queue: Array[Node] = [root]
	while not queue.is_empty():
		var cur: Node = queue.pop_front() as Node
		if cur is BaseButton:
			var btn: BaseButton = cur as BaseButton
			if btn.visible and not btn.disabled and btn.focus_mode != Control.FOCUS_NONE and btn.is_visible_in_tree():
				btn.grab_focus()
				return true
		for ch: Node in cur.get_children():
			queue.append(ch)
	return false
