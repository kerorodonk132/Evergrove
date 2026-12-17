class_name About
## The game's copyright notice, and the licence texts of Godot Engine and the
## third-party code inside it (which must be shown to players; see
## https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).
## The full terms for the game are in LICENSE in the repository.

const OWNER := "kerorodonk132"
const COPYRIGHT := "© 2026 kerorodonk132. All rights reserved."


static func text() -> String:
	var t := ""
	t += "Thistlewake\n" + Lang.t(COPYRIGHT) + "\n\n"
	t += Lang.t("This game and its code, art, sound, music and text belong to kerorodonk132. You may play it for free. You may not sell it, re-upload it, share copies of it, or reuse any part of it without written permission.") + "\n\n"
	t += Lang.t("Made with Godot Engine.") + "\n\n"
	t += "— Godot Engine —\n"
	t += "This game uses Godot Engine, available under the following license:\n\n"
	t += Engine.get_license_text().strip_edges() + "\n\n"
	t += "— Third-party components in Godot Engine —\n"
	var used := {}
	for c in Engine.get_copyright_info():
		var comp: Dictionary = c
		var lines: Array = []
		for part in comp.get("parts", []):
			var p: Dictionary = part
			for line in p.get("copyright", []):
				lines.append(str(line))
			used[str(p.get("license", ""))] = true
		t += "%s: %s\n" % [str(comp.get("name", "?")), "; ".join(PackedStringArray(lines))]
	t += "\nFreeType: Portions of this software are copyright © The FreeType Project (www.freetype.org). All rights reserved.\n"
	# The full text of every licence those components use.
	var texts: Dictionary = Engine.get_license_info()
	var names: Array = used.keys()
	names.sort()
	for n in names:
		if texts.has(n):
			t += "\n— %s —\n%s\n" % [str(n), str(texts[n]).strip_edges()]
	t += "\nMore: https://godotengine.org/license\n"
	return t
