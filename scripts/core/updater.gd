class_name Updater
extends Node
## Checks GitHub for a newer build when the game starts. If there is one, the
## title screen shows a button that downloads it (Windows/Linux: a zip;
## Android: the APK, which keeps your save when installed over the old one).
##
## How builds are numbered: the GitHub Actions build writes its run number into
## build_info.txt before exporting, and publishes every build as a release
## named "build-<number>" with the files in ASSETS attached.
## Games built on your own PC have no build_info.txt, so they never check.
## The full game never checks: its builds are private drafts the public
## GitHub API can't see (and the latest public release is the demo).

signal update_found(build: int, url: String, notes: String)

## The GitHub repo the releases come from. It must be public for players to download.
const REPO := "kerorodonk132/Evergrove"
const ASSETS := {
	"windows": "Thistlewake-windows.zip",
	"linux": "Thistlewake-linux.zip",
	"android": "Thistlewake.apk",
}

var local_build := 0
var latest_build := 0
var download_url := ""
var _http: HTTPRequest


static func read_local_build() -> int:
	if not FileAccess.file_exists("res://build_info.txt"):
		return 0
	return FileAccess.get_file_as_string("res://build_info.txt").strip_edges().to_int()


static func platform_asset() -> String:
	if OS.has_feature("android"):
		return str(ASSETS["android"])
	if OS.has_feature("windows"):
		return str(ASSETS["windows"])
	if OS.has_feature("linuxbsd"):
		return str(ASSETS["linux"])
	return ""


func check() -> void:
	local_build = read_local_build()
	if Edition.FULL or local_build <= 0 or platform_asset() == "" or OS.has_feature("web"):
		return
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	var headers := PackedStringArray(["Accept: application/vnd.github+json", "User-Agent: Thistlewake-updater"])
	if _http.request("https://api.github.com/repos/%s/releases/latest" % REPO, headers) != OK:
		_http.queue_free()


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _http != null:
		_http.queue_free()
		_http = null
	# No internet, rate-limited or private repo: just stay quiet.
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var tag := str(data.get("tag_name", ""))
	if not tag.begins_with("build-"):
		return
	var newest := tag.trim_prefix("build-").to_int()
	if newest <= local_build:
		return
	var want := platform_asset()
	var url := str(data.get("html_url", ""))
	var assets = data.get("assets", [])
	if typeof(assets) == TYPE_ARRAY:
		for a in assets:
			if typeof(a) == TYPE_DICTIONARY and str(a.get("name", "")) == want:
				url = str(a.get("browser_download_url", url))
	var notes := str(data.get("body", "")).strip_edges().split("\n")[0].left(90)
	latest_build = newest
	download_url = url
	update_found.emit(newest, url, notes)
