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
##
## On Android the player taps to download the new APK (it's big, and they may
## be on mobile data) into user://update. "Install update" then hands it to
## Android's own installer through Godot's file provider (OS.shell_open), and
## the player taps Update there. The first time, Android asks them to allow
## "Install unknown apps" for the game: OS.request_permission opens that
## setting, and when they come back the installer opens by itself. The new APK
## is signed with the same key, so it installs over this one and keeps the save.
## (Apps from Google Play may not do this: a Play version must drop it.)
## The demo and the full game update separately: the demo follows the
## "build-<number>" releases (GitHub's "latest"), the full game the
## "full-build-<number>" ones (see FULL_ASSETS, tag_prefix).

signal update_found(build: int, url: String, notes: String)
signal download_progress(frac: float)
## ok: the new version is unpacked and ready (install_and_restart), or why not.
signal download_finished(ok: bool, reason: String)
## Android install steps: "permission" (sent to the Install unknown apps
## setting), "installer" (Android's installer is open), "blocked" (came back
## without allowing installs) or "failed" (the installer wouldn't open).
signal install_step(step: String)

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
const FULL_ASSETS := {
	"windows": "Thistlewake-full-windows.zip",
	"linux": "Thistlewake-full-linux.zip",
	"android": "Thistlewake-full.apk",
}

var local_build := 0
var latest_build := 0
var download_url := ""
## Size of this platform's download in bytes (from GitHub), 0 if unknown.
var download_size := 0
var _http: HTTPRequest
var _awaiting_permission := false
const APK := "user://update/Thistlewake.apk"
const APK_BUILD := "user://update/apk_build.txt"
const INSTALL_PERMISSION := "android.permission.REQUEST_INSTALL_PACKAGES"


static func read_local_build() -> int:
	if not FileAccess.file_exists("res://build_info.txt"):
		return 0
	return FileAccess.get_file_as_string("res://build_info.txt").strip_edges().to_int()


static func platform_asset() -> String:
	var table: Dictionary = FULL_ASSETS if Edition.FULL else ASSETS
	if OS.has_feature("android"):
		return str(table["android"])
	if OS.has_feature("windows"):
		return str(table["windows"])
	if OS.has_feature("linuxbsd"):
		return str(table["linux"])
	return ""


## The tag this edition's releases use: "build-110" or "full-build-110".
static func tag_prefix() -> String:
	return "full-build-" if Edition.FULL else "build-"


## Whether this copy can update itself: on Android, or on Windows or Linux
## in a folder it may write to (not, say, Program Files).
static func can_self_update() -> bool:
	if _can_self != -1:
		return _can_self == 1
	_can_self = 0
	if OS.has_feature("editor"):
		return false
	if OS.has_feature("android"):
		_can_self = 1
		return true
	if not (OS.has_feature("windows") or OS.has_feature("linuxbsd")):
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
	if local_build <= 0 or platform_asset() == "" or OS.has_feature("web"):
		return
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	var headers := PackedStringArray(["Accept: application/vnd.github+json", "User-Agent: Thistlewake-updater"])
	# The demo's releases are GitHub's "latest"; the full game picks the
	# newest "full-build-" release from the list.
	var url := "https://api.github.com/repos/%s/releases%s" % [REPO, "?per_page=30" if Edition.FULL else "/latest"]
	if _http.request(url, headers) != OK:
		_http.queue_free()


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _http != null:
		_http.queue_free()
		_http = null
	# No internet, rate-limited or private repo: just stay quiet.
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) == TYPE_ARRAY:
		data = newest_release(data, tag_prefix())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var tag := str(data.get("tag_name", ""))
	if not tag.begins_with(tag_prefix()):
		return
	var newest := tag.trim_prefix(tag_prefix()).to_int()
	if newest <= local_build:
		return
	var want := platform_asset()
	var url := str(data.get("html_url", ""))
	var assets = data.get("assets", [])
	if typeof(assets) == TYPE_ARRAY:
		for a in assets:
			if typeof(a) == TYPE_DICTIONARY and str(a.get("name", "")) == want:
				url = str(a.get("browser_download_url", url))
				download_size = int(a.get("size", 0))
	var notes := str(data.get("body", "")).strip_edges().split("\n")[0].left(90)
	latest_build = newest
	download_url = url
	# Already downloaded this APK last time (but didn't install it): no need to fetch it again.
	if OS.has_feature("android") and _saved_apk_build() == newest:
		state = "ready"
	update_found.emit(newest, url, notes)


## The published (not draft) release with the highest build number whose tag
## starts with [param prefix], or null.
static func newest_release(list: Array, prefix: String) -> Variant:
	var best: Variant = null
	var best_n := -1
	for r in list:
		if typeof(r) != TYPE_DICTIONARY or bool(r.get("draft", false)):
			continue
		var tag := str(r.get("tag_name", ""))
		if not tag.begins_with(prefix):
			continue
		var n := tag.trim_prefix(prefix).to_int()
		if n > best_n:
			best_n = n
			best = r
	return best


# ---------------------------------------------------------------- self-update

## Downloads download_url (this platform's zip) and unpacks it, in the
## background. Ends with download_finished.
func start_download() -> void:
	if state == "downloading" or download_url == "":
		return
	state = "downloading"
	DirAccess.make_dir_recursive_absolute(DIR)
	_dl = HTTPRequest.new()
	_dl.download_file = APK + ".part" if OS.has_feature("android") else DIR.path_join("update.zip")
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
	if OS.has_feature("android"):
		_finish_apk()
		return
	var why := _unpack(DIR.path_join("update.zip"), DIR.path_join("new"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR.path_join("update.zip")))
	if why != "":
		_fail(why)
		return
	state = "ready"
	download_finished.emit(true, "")


## The APK arrived as Thistlewake.apk.part: check it's really an APK (a zip),
## then give it its proper name.
func _finish_apk() -> void:
	var part := ProjectSettings.globalize_path(APK + ".part")
	var f := FileAccess.open(part, FileAccess.READ)
	var head := PackedByteArray()
	if f != null:
		head = f.get_buffer(2)
		f.close()
	if head.size() < 2 or head[0] != 0x50 or head[1] != 0x4B:
		DirAccess.remove_absolute(part)
		_fail("the download isn't an APK")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(APK))
	if DirAccess.rename_absolute(part, ProjectSettings.globalize_path(APK)) != OK:
		_fail("couldn't save the APK")
		return
	var b := FileAccess.open(APK_BUILD, FileAccess.WRITE)
	if b != null:
		b.store_string(str(latest_build))
		b.close()
	state = "ready"
	download_finished.emit(true, "")


func _saved_apk_build() -> int:
	if not FileAccess.file_exists(APK) or not FileAccess.file_exists(APK_BUILD):
		return 0
	return FileAccess.get_file_as_string(APK_BUILD).strip_edges().to_int()


## Android: opens Android's installer on the downloaded APK. The first time,
## Android has to be told the game may install apps: that sends the player to
## the setting, and the installer opens when they come back (_notification).
func install_android() -> void:
	if state != "ready":
		return
	if not OS.request_permission(INSTALL_PERMISSION):
		_awaiting_permission = true
		install_step.emit("permission")
		return
	_open_installer()


func _open_installer() -> void:
	if OS.shell_open(ProjectSettings.globalize_path(APK)) == OK:
		install_step.emit("installer")
	else:
		install_step.emit("failed")


func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_RESUMED or not _awaiting_permission:
		return
	_awaiting_permission = false
	match _android_can_install():
		1:
			_open_installer()
		0:
			install_step.emit("blocked")
		_:
			# Can't tell: let the player tap Install again (that checks properly).
			install_step.emit("blocked")


## 1 if Android lets this game install apps, 0 if not, -1 if it can't be told.
## (Asks Android directly, so it never opens the setting.)
static func _android_can_install() -> int:
	if not Engine.has_singleton("AndroidRuntime"):
		return -1
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return -1
	var manager = activity.getPackageManager()
	if manager == null:
		return -1
	var allowed = manager.canRequestPackageInstalls()
	if typeof(allowed) != TYPE_BOOL:
		return -1
	return 1 if allowed else 0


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
	DirAccess.remove_absolute(base.path_join("Thistlewake.apk.part"))
	_wipe(base.path_join("new"))
	# An APK for this build or older has been installed (or is out of date).
	if FileAccess.file_exists(APK) and _saved_apk_build() <= local_build:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(APK))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(APK_BUILD))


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
