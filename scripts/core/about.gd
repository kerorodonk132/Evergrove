class_name About
## The game's copyright notice, and the licence texts of Godot Engine and the
## third-party code inside it (which must be shown to players; see
## https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).
## The full terms for the game are in LICENSE in the repository.

const OWNER := "kerorodonk132"
const COPYRIGHT := "© 2026 kerorodonk132. All rights reserved."


## The whole notice as pages, so no single page is huge (one giant text block
## costs a lot of memory on phones). Page 1: the game, Godot's licence and the
## parts inside Godot; page 2: their copyright lines; then one page for each
## licence those parts use.
static func pages() -> Array:
	var out: Array = []
	var first := "Thistlewake\n" + Lang.t(COPYRIGHT) + "\n\n"
	first += Lang.t("This game and its code, art, sound, music and text belong to kerorodonk132. You may play it for free. You may not sell it, re-upload it, share copies of it, or reuse any part of it without written permission.") + "\n\n"
	first += Lang.t("Made with Godot Engine.") + "\n\n"
	first += "— Godot Engine —\n"
	first += "This game uses Godot Engine, available under the following license:\n\n"
	first += Engine.get_license_text().strip_edges() + "\n\n"
	first += "Godot Engine includes third-party components (copyrights and licenses on the next pages): "
	var comp_names: Array = []
	var copyrights := "— Third-party components in Godot Engine —\n"
	var used := {}
	for c in Engine.get_copyright_info():
		var comp: Dictionary = c
		comp_names.append(str(comp.get("name", "?")))
		var lines: Array = []
		for part in comp.get("parts", []):
			var p: Dictionary = part
			for line in p.get("copyright", []):
				lines.append(str(line))
			used[str(p.get("license", ""))] = true
		copyrights += "%s: %s\n" % [str(comp.get("name", "?")), "; ".join(PackedStringArray(lines))]
	copyrights += "\nFreeType: Portions of this software are copyright © The FreeType Project (www.freetype.org). All rights reserved.\n"
	first += ", ".join(PackedStringArray(comp_names)) + ".\n\nMore: https://godotengine.org/license"
	out.append(first)
	out.append(copyrights)
	var texts: Dictionary = Engine.get_license_info()
	var names: Array = used.keys()
	names.sort()
	for n in names:
		if texts.has(n):
			out.append("— %s —\n%s" % [str(n), str(texts[n]).strip_edges()])
	return out


## Everything in one text (for checks; the game shows pages()).
static func text() -> String:
	return "\n\n".join(PackedStringArray(pages()))
