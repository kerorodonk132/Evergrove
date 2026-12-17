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
##
## On Windows and Linux the game also updates itself (see start_download):
## the new zip downloads in the background and is unpacked into
## user://update/new; "Restart to update" then hands over to a tiny script
## that waits for the game to close, copies the new files over the old ones
## and starts the game again. Saves live in user://, so they're untouched.
## Android can't install updates by itself (only Google Play can), so there
## the button opens the APK download in the browser, as before.
## The full game never checks: its builds are private drafts the public
## GitHub API can't see (and the latest public release is the demo).

signal update_found(build: int, url: String, notes: String)
signal download_progress(frac: float)
## ok: the new version is unpacked and ready (install_and_restart), or why not.
signal download_finished(ok: bool, reason: String)

const DIR := "user://update"
## "idle", "downloading", "ready" or "failed".
var state := "idle"
## Extra arguments for the restarted game (the build's self-test uses these).
var restart_args: PackedStringArray = []
var _dl: HTTPRequest
static var _can_self := -1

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


## Whether this copy can update itself: a Windows or Linux demo build in a
## folder it may write to (not, say, Program Files).
static func can_self_update() -> bool:
	if _can_self != -1:
		return _can_self == 1
	_can_self = 0
	if Edition.FULL or OS.has_feature("editor") or not (OS.has_feature("windows") or OS.has_feature("linuxbsd")):
		return false
	var probe := OS.get_executable_path().get_base_dir().path_join(".thistlewake_write_test")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	_can_self = 1
	return true


func check() -> void:
	local_build = read_local_build()
	_clear_leftovers()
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


# ---------------------------------------------------------------- self-update

## Downloads download_url (this platform's zip) and unpacks it, in the
## background. Ends with download_finished.
func start_download() -> void:
	if state == "downloading" or download_url == "":
		return
	state = "downloading"
	DirAccess.make_dir_recursive_absolute(DIR)
	_dl = HTTPRequest.new()
	_dl.download_file = DIR.path_join("update.zip")
	_dl.use_threads = true
	_dl.max_redirects = 8
	add_child(_dl)
	_dl.request_completed.connect(_on_downloaded)
	if _dl.request(download_url, PackedStringArray(["User-Agent: Thistlewake-updater"])) != OK:
		_fail("couldn't start the download")
		return
	set_process(true)


func _process(_delta: float) -> void:
	if state != "downloading" or _dl == null:
		set_process(false)
		return
	var total := _dl.get_body_size()
	if total > 0:
		download_progress.emit(clampf(float(_dl.get_downloaded_bytes()) / float(total), 0.0, 1.0))


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if _dl != null:
		_dl.queue_free()
		_dl = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("download failed (%d, %d)" % [result, code])
		return
	var why := _unpack(DIR.path_join("update.zip"), DIR.path_join("new"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR.path_join("update.zip")))
	if why != "":
		_fail(why)
		return
	state = "ready"
	download_finished.emit(true, "")


func _fail(reason: String) -> void:
	state = "failed"
	download_finished.emit(false, reason)


func _main_file() -> String:
	return "Thistlewake.exe" if OS.has_feature("windows") else "Thistlewake.x86_64"


## Unpacks the zip into out_dir (emptied first). Returns "" or what went wrong.
func _unpack(zip_path: String, out_dir: String) -> String:
	_wipe(ProjectSettings.globalize_path(out_dir))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		return "the download isn't a zip"
	var found := false
	for name in z.get_files():
		var rel := str(name)
		if rel.ends_with("/"):
			DirAccess.make_dir_recursive_absolute(out_dir.path_join(rel))
			continue
		DirAccess.make_dir_recursive_absolute(out_dir.path_join(rel).get_base_dir())
		var f := FileAccess.open(out_dir.path_join(rel), FileAccess.WRITE)
		if f == null:
			z.close()
			return "couldn't write %s" % rel
		f.store_buffer(z.read_file(rel))
		f.close()
		if rel == _main_file():
			found = true
	z.close()
	return "" if found else "the zip has no %s" % _main_file()


## Removes the downloaded zip and unpacked files from an earlier update, which
## are already installed (or no longer wanted) by the time the game starts again.
func _clear_leftovers() -> void:
	var base := ProjectSettings.globalize_path(DIR)
	if not DirAccess.dir_exists_absolute(base):
		return
	DirAccess.remove_absolute(base.path_join("update.zip"))
	_wipe(base.path_join("new"))


func _wipe(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	for sub in d.get_directories():
		_wipe(dir.path_join(sub))
	DirAccess.remove_absolute(dir)


## Writes the little hand-over script, starts it, and quits. The script waits
## for this game to close, copies the new files in and starts the game again.
func install_and_restart() -> void:
	if state != "ready":
		return
	var exe := OS.get_executable_path()
	var game_dir := exe.get_base_dir()
	var new_dir := ProjectSettings.globalize_path(DIR.path_join("new"))
	var log_path := ProjectSettings.globalize_path(DIR.path_join("restart.log"))
	# The script notes when it has copied the files (for the build's test).
	var done_path := ProjectSettings.globalize_path(DIR.path_join("applied.txt"))
	var pid := OS.get_process_id()
	var args := " ".join(restart_args)
	if OS.has_feature("windows"):
		var w_exe := exe.replace("/", "\\")
		var w_game := game_dir.replace("/", "\\")
		var w_new := new_dir.replace("/", "\\")
		var bat := ProjectSettings.globalize_path(DIR.path_join("apply_update.bat"))
		var lines := PackedStringArray([
			"@echo off",
			":wait",
			"tasklist /FI \"PID eq %d\" 2>NUL | find \"%d\" >NUL" % [pid, pid],
			# (ping, not timeout: timeout refuses to run without a console)
			"if not errorlevel 1 (ping -n 2 127.0.0.1 >NUL & goto wait)",
			"xcopy \"%s\\*\" \"%s\" /E /Y /Q /I /C >NUL" % [w_new, w_game],
			"if /I not \"%s\"==\"%s\\%s\" copy /Y \"%s\\%s\" \"%s\" >NUL" % [w_exe, w_game, _main_file(), w_new, _main_file(), w_exe],
			"echo applied> \"%s\"" % done_path.replace("/", "\\"),
			"start \"\" \"%s\" %s" % [w_exe, args],
		])
		var f := FileAccess.open(bat, FileAccess.WRITE)
		f.store_string("\r\n".join(lines) + "\r\n")
		f.close()
		OS.create_process("cmd.exe", PackedStringArray(["/c", bat.replace("/", "\\")]))
	else:
		var sh := ProjectSettings.globalize_path(DIR.path_join("apply_update.sh"))
		var lines := PackedStringArray([
			"#!/bin/sh",
			"while kill -0 %d 2>/dev/null; do sleep 0.3; done" % pid,
			"cp -rf '%s'/. '%s'/" % [new_dir, game_dir],
			"[ '%s' != '%s/%s' ] && cp -f '%s/%s' '%s'" % [exe, game_dir, _main_file(), new_dir, _main_file(), exe],
			"chmod +x '%s'" % exe,
			"echo applied > '%s'" % done_path,
			"'%s' %s > '%s' 2>&1 &" % [exe, args, log_path],
		])
		var f := FileAccess.open(sh, FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
		f.close()
		OS.create_process("/bin/sh", PackedStringArray([sh]))
	get_tree().quit()
