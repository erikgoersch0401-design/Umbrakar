extends Node

## Eigenstaendiger Auto-Updater fuer Umbrakar: Hollow (v0.45.0).
## Prueft gegen das rollende GitHub-Release "latest" von erikgoersch0401-design/Umbrakar:
## 1) Primaer ueber bereits angemeldete GitHub CLI ("gh") im Hintergrund-Thread (funktioniert sofort mit privatem Repo!)
## 2) Fallback ueber GitHub REST API (HTTPRequest) mit optionalem lokalem Read-Only-Token (user://updater_config.json)
## 3) Immer verfuegbar: Browser-Fallback "GitHub-Release oeffnen"
## WICHTIG: Niemals Tokens loggen, committen oder in Screenshots anzeigen.

signal check_started
signal check_finished(result: Dictionary)
signal download_progress(percent: float, downloaded_bytes: int, total_bytes: int, status_text: String)
signal download_finished(ok: bool, file_path: String, error_msg: String)
signal state_changed

const REPO_SLUG := "erikgoersch0401-design/Umbrakar"
const RELEASE_TAG := "latest"
const GITHUB_RELEASE_URL := "https://github.com/erikgoersch0401-design/Umbrakar/releases/tag/latest"
const GITHUB_API_RELEASE_URL := "https://api.github.com/repos/erikgoersch0401-design/Umbrakar/releases/tags/latest"
const EXE_ASSET_NAME := "Umbrakar-Hollow.exe"
const SETUP_ASSET_NAME := "Umbrakar-Hollow-Setup.exe"
const VERSION_ASSET_NAME := "version.json"
const DEFAULT_CONFIG_PATH := "user://updater_config.json"

var config_path: String = DEFAULT_CONFIG_PATH
var is_checking: bool = false
var is_downloading: bool = false
var last_result: Dictionary = {}
var last_manifest: Dictionary = {}
var status_text: String = "Noch nicht geprüft."

var _worker_thread: Thread = null
var _dl_poll_active: bool = false
var _dl_temp_dir: String = ""
var _dl_target_name: String = ""
var _dl_expected_bytes: int = 0
var _dl_expected_sha256: String = ""
var _dl_http: HTTPRequest = null
var _api_http: HTTPRequest = null
var _ver_http: HTTPRequest = null
var _pending_release_json: Dictionary = {}
var _pending_asset_info: Dictionary = {}
var _cached_gh_exe: String = "__unset__"


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	if _worker_thread != null and _worker_thread.is_started():
		_worker_thread.wait_to_finish()
		_worker_thread = null


func _process(_delta: float) -> void:
	if not is_downloading:
		set_process(false)
		return
	var got_bytes := 0
	var total_bytes := _dl_expected_bytes
	if _dl_http != null and is_instance_valid(_dl_http):
		got_bytes = _dl_http.get_downloaded_bytes()
		var body_sz := _dl_http.get_body_size()
		if body_sz > 0:
			total_bytes = body_sz
	elif _dl_poll_active and not _dl_temp_dir.is_empty():
		got_bytes = _measure_temp_download_bytes(_dl_temp_dir, _dl_target_name)
	var pct := 0.0
	if total_bytes > 0:
		pct = clampf((float(got_bytes) / float(total_bytes)) * 100.0, 0.0, 99.5)
	var mb_got := float(got_bytes) / 1048576.0
	var mb_tot := float(total_bytes) / 1048576.0
	var txt := "Lade Update… %.1f MB / %.1f MB (%.0f %%)" % [mb_got, mb_tot, pct] if total_bytes > 0 else "Lade Update… %.1f MB" % mb_got
	status_text = txt
	download_progress.emit(pct, got_bytes, total_bytes, txt)


static func parse_semver(ver: String) -> Array[int]:
	var clean := ver.strip_edges()
	if clean.begins_with("v") or clean.begins_with("V"):
		clean = clean.substr(1)
	var dash_pos := clean.find("-")
	if dash_pos >= 0:
		clean = clean.substr(0, dash_pos)
	var parts := clean.split(".")
	var major := int(parts[0]) if parts.size() > 0 and parts[0].is_valid_int() else 0
	var minor := int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 0
	var patch := int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 0
	return [major, minor, patch]


static func compare_versions(a: String, b: String) -> int:
	var va := parse_semver(a)
	var vb := parse_semver(b)
	for i in 3:
		if va[i] < vb[i]:
			return -1
		if va[i] > vb[i]:
			return 1
	return 0


static func is_remote_newer(local_ver: String, local_commit: String, remote_ver: String, remote_commit: String) -> bool:
	var rv := remote_ver.strip_edges()
	if rv.is_empty():
		return false
	var cmp := compare_versions(rv, local_ver)
	if cmp > 0:
		return true
	if cmp < 0:
		return false
	var lc := local_commit.strip_edges().to_lower()
	var rc := remote_commit.strip_edges().to_lower()
	if lc.is_empty() or rc.is_empty() or lc == "local" or rc == "local":
		return false
	if lc == rc or lc.begins_with(rc) or rc.begins_with(lc):
		return false
	return true


static func get_local_build_info(build_info_path: String = GameConfig.BUILD_INFO_PATH) -> Dictionary:
	var out := {
		"version": GameConfig.BUILD_VERSION,
		"phase": GameConfig.BUILD_PHASE,
		"commit": "local",
		"built_at": ""
	}
	if FileAccess.file_exists(build_info_path):
		var f := FileAccess.open(build_info_path, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				out["version"] = str(parsed.get("version", out["version"]))
				out["phase"] = str(parsed.get("phase", out["phase"]))
				out["commit"] = str(parsed.get("commit", out["commit"]))
				out["built_at"] = str(parsed.get("built_at", ""))
	return out


static func parse_release_manifest(version_json: Dictionary, release_json: Dictionary = {}) -> Dictionary:
	var assets_map: Dictionary = {}
	var raw_assets = release_json.get("assets", [])
	if typeof(raw_assets) == TYPE_ARRAY:
		for a_var in raw_assets:
			if typeof(a_var) != TYPE_DICTIONARY:
				continue
			var a: Dictionary = a_var
			var nm := str(a.get("name", ""))
			if nm.is_empty():
				continue
			assets_map[nm] = {
				"name": nm,
				"size": int(a.get("size", 0)),
				"url": str(a.get("browser_download_url", a.get("url", ""))),
				"api_url": str(a.get("apiUrl", a.get("url", ""))),
			}
	var notes := str(release_json.get("body", version_json.get("notes", "")))
	var rel_name := str(release_json.get("name", ""))
	var ver := str(version_json.get("version", "")).strip_edges()
	if ver.is_empty() and not rel_name.is_empty():
		var rx := RegEx.new()
		if rx.compile("v\\d+\\.\\d+\\.\\d+") == OK:
			var m := rx.search(rel_name)
			if m != null:
				ver = m.get_string()
	return {
		"version": ver,
		"phase": str(version_json.get("phase", "")),
		"commit": str(version_json.get("commit", "")),
		"built_at": str(version_json.get("built_at", release_json.get("publishedAt", release_json.get("published_at", "")))),
		"notes": notes,
		"sha256_exe": str(version_json.get("sha256_exe", "")).to_lower(),
		"sha256_setup": str(version_json.get("sha256_setup", "")).to_lower(),
		"assets": assets_map,
		"release_url": GITHUB_RELEASE_URL,
	}


static func extract_redirect_location(headers: PackedStringArray) -> String:
	for h in headers:
		var line := str(h).strip_edges()
		if line.to_lower().begins_with("location:"):
			return line.substr(9).strip_edges()
	return ""


static func pick_best_asset(manifest: Dictionary, is_installed: bool) -> Dictionary:
	var assets: Dictionary = manifest.get("assets", {})
	if is_installed and assets.has(SETUP_ASSET_NAME):
		var s: Dictionary = (assets[SETUP_ASSET_NAME] as Dictionary).duplicate()
		s["mode"] = "installed"
		s["sha256"] = str(manifest.get("sha256_setup", ""))
		return s
	if assets.has(EXE_ASSET_NAME):
		var e: Dictionary = (assets[EXE_ASSET_NAME] as Dictionary).duplicate()
		e["mode"] = "portable"
		e["sha256"] = str(manifest.get("sha256_exe", ""))
		return e
	if assets.has(SETUP_ASSET_NAME):
		var s2: Dictionary = (assets[SETUP_ASSET_NAME] as Dictionary).duplicate()
		s2["mode"] = "installed"
		s2["sha256"] = str(manifest.get("sha256_setup", ""))
		return s2
	return {}


static func build_windows_update_script(
	mode: String,
	downloaded_file: String,
	current_exe: String,
	pid: int,
	target_exe_after_setup: String = ""
) -> String:
	var dl_win := downloaded_file.replace("/", "\\")
	var cur_win := current_exe.replace("/", "\\")
	var tgt_win := (target_exe_after_setup if not target_exe_after_setup.is_empty() else current_exe).replace("/", "\\")
	var tmp_dir := dl_win.get_base_dir()
	var lines: Array[String] = [
		"@echo off",
		"setlocal",
		"set \"PID=%d\"" % pid,
		"set \"DL=%s\"" % dl_win,
		"set \"CUR=%s\"" % cur_win,
		"set \"TGT=%s\"" % tgt_win,
		"set \"BAK=%s.bak\"" % cur_win,
		"set \"TMPDIR=%s\"" % tmp_dir,
		"set /a WAITS=0",
		":waitloop",
		"tasklist /FI \"PID eq %PID%\" /NH 2>NUL | find /I \"%PID%\" >NUL",
		"if errorlevel 1 goto apply",
		"set /a WAITS+=1",
		"if %WAITS% GEQ 20 goto apply",
		"timeout /t 1 /nobreak >NUL",
		"goto waitloop",
		":apply",
	]
	if mode == "installed":
		lines.append("\"%DL%\" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /CLOSEAPPLICATIONS /SP-")
		lines.append("timeout /t 2 /nobreak >NUL")
		lines.append("if exist \"%TGT%\" start \"\" \"%TGT%\"")
	else:
		lines.append("set /a RETRIES=0")
		lines.append(":copyloop")
		lines.append("if exist \"%BAK%\" del /F /Q \"%BAK%\" >NUL 2>&1")
		lines.append("if exist \"%CUR%\" move /Y \"%CUR%\" \"%BAK%\" >NUL 2>&1")
		lines.append("copy /Y \"%DL%\" \"%CUR%\" >NUL 2>&1")
		lines.append("if not errorlevel 1 goto copydone")
		lines.append("if exist \"%BAK%\" if not exist \"%CUR%\" move /Y \"%BAK%\" \"%CUR%\" >NUL 2>&1")
		lines.append("set /a RETRIES+=1")
		lines.append("if %RETRIES% GEQ 10 goto copydone")
		lines.append("timeout /t 1 /nobreak >NUL")
		lines.append("goto copyloop")
		lines.append(":copydone")
		lines.append("if exist \"%BAK%\" del /F /Q \"%BAK%\" >NUL 2>&1")
		lines.append("if exist \"%CUR%\" start \"\" \"%CUR%\"")
	lines.append("del /F /Q \"%DL%\" >NUL 2>&1")
	lines.append("rmdir /S /Q \"%TMPDIR%\" >NUL 2>&1")
	lines.append("exit /b 0")
	return "\r\n".join(lines) + "\r\n"


func load_github_token() -> String:
	if not FileAccess.file_exists(config_path):
		return ""
	var f := FileAccess.open(config_path, FileAccess.READ)
	if f == null:
		return ""
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return ""
	return str(parsed.get("github_token", "")).strip_edges()


func save_github_token(token: String) -> bool:
	var clean := token.strip_edges()
	var payload := {"github_token": clean}
	var f := FileAccess.open(config_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	state_changed.emit()
	return true


func has_github_token() -> bool:
	return not load_github_token().is_empty()


func is_installed_windows_app() -> bool:
	if not (OS.has_feature("windows") and not OS.has_feature("editor")):
		return false
	var exe_dir := OS.get_executable_path().get_base_dir()
	return FileAccess.file_exists(exe_dir.path_join("unins000.exe"))


func can_self_update() -> bool:
	return OS.has_feature("windows") and not OS.has_feature("editor")


func find_gh_executable() -> String:
	if _cached_gh_exe != "__unset__":
		return _cached_gh_exe
	var out: Array = []
	if OS.execute("gh", ["--version"], out, false) == OK:
		_cached_gh_exe = "gh"
		return _cached_gh_exe
	if OS.has_feature("windows"):
		var candidates: Array[String] = [
			"C:/Program Files/GitHub CLI/gh.exe",
			OS.get_environment("LOCALAPPDATA").path_join("Programs/GitHub CLI/gh.exe"),
		]
		for c in candidates:
			if not c.is_empty() and FileAccess.file_exists(c):
				_cached_gh_exe = c
				return _cached_gh_exe
	_cached_gh_exe = ""
	return ""


func open_release_page() -> void:
	OS.shell_open(GITHUB_RELEASE_URL)


func set_simulated_result(result: Dictionary, manifest: Dictionary = {}) -> void:
	last_result = result.duplicate(true)
	if not manifest.is_empty():
		last_manifest = manifest.duplicate(true)
	status_text = str(result.get("message", status_text))
	check_finished.emit(last_result)
	state_changed.emit()


func check_for_updates(silent: bool = false) -> void:
	if is_checking or is_downloading:
		return
	if silent and DisplayServer.get_name() == "headless":
		return
	is_checking = true
	status_text = "Suche nach Updates…"
	check_started.emit()
	state_changed.emit()

	var gh_exe := find_gh_executable()
	if not gh_exe.is_empty():
		if _worker_thread != null and _worker_thread.is_started():
			_worker_thread.wait_to_finish()
		_worker_thread = Thread.new()
		_worker_thread.start(_thread_check_via_gh.bind(gh_exe))
		return
	_start_http_check()


func _thread_check_via_gh(gh_exe: String) -> void:
	var out: Array = []
	var code := OS.execute(
		gh_exe,
		["release", "view", RELEASE_TAG, "--repo", REPO_SLUG, "--json", "tagName,name,publishedAt,body,assets"],
		out,
		true
	)
	if code != 0 or out.is_empty():
		call_deferred("_on_gh_check_failed")
		return
	var parsed = JSON.parse_string(str(out[0]))
	if typeof(parsed) != TYPE_DICTIONARY:
		call_deferred("_on_gh_check_failed")
		return
	var rel_json: Dictionary = parsed
	var tmp_dir := OS.get_temp_dir().path_join("umbrakar-update")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var ver_out: Array = []
	var ver_code := OS.execute(
		gh_exe,
		["release", "download", RELEASE_TAG, "--repo", REPO_SLUG, "--pattern", VERSION_ASSET_NAME, "--dir", tmp_dir, "--clobber"],
		ver_out,
		true
	)
	var ver_json: Dictionary = {}
	var ver_path := tmp_dir.path_join(VERSION_ASSET_NAME)
	if ver_code == 0 and FileAccess.file_exists(ver_path):
		var vf := FileAccess.open(ver_path, FileAccess.READ)
		if vf != null:
			var vp = JSON.parse_string(vf.get_as_text())
			vf.close()
			if typeof(vp) == TYPE_DICTIONARY:
				ver_json = vp
	call_deferred("_finish_check_with_data", ver_json, rel_json, "gh")


func _on_gh_check_failed() -> void:
	if _worker_thread != null and _worker_thread.is_started():
		_worker_thread.wait_to_finish()
		_worker_thread = null
	_start_http_check()


func _start_http_check() -> void:
	if _api_http != null and is_instance_valid(_api_http):
		_api_http.queue_free()
	_api_http = HTTPRequest.new()
	_api_http.timeout = 20.0
	add_child(_api_http)
	_api_http.request_completed.connect(_on_api_release_completed)
	var headers := PackedStringArray([
		"User-Agent: Umbrakar-Hollow-Updater",
		"Accept: application/vnd.github+json",
	])
	var tok := load_github_token()
	if not tok.is_empty():
		headers.append("Authorization: Bearer " + tok)
	var err := _api_http.request(GITHUB_API_RELEASE_URL, headers)
	if err != OK:
		_finish_check_error("Netzwerkfehler beim Start der Update-Prüfung (Code %d)." % err)


func _on_api_release_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _api_http != null and is_instance_valid(_api_http):
		_api_http.queue_free()
		_api_http = null
	if result != HTTPRequest.RESULT_SUCCESS:
		_finish_check_error("Keine Verbindung zu GitHub Releases möglich. Du kannst das Release auch direkt im Browser öffnen.")
		return
	if response_code == 401 or response_code == 403 or response_code == 404:
		var msg := (
			"Privates GitHub-Repo: Für die automatische Prüfung bitte einmal 'gh auth login' nutzen oder unten optional einen Read-Only-Token eintragen."
			if not has_github_token()
			else "Zugriff abgelehnt (HTTP %d). Bitte Token prüfen oder das Release direkt im Browser öffnen." % response_code
		)
		_finish_check_error(msg, true)
		return
	if response_code != 200:
		_finish_check_error("GitHub API antwortete mit HTTP %d." % response_code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_finish_check_error("Ungültige Antwort von GitHub Releases.")
		return
	_pending_release_json = parsed
	var raw_assets: Array = _pending_release_json.get("assets", [])
	var ver_url := ""
	var tok := load_github_token()
	for a_var in raw_assets:
		if typeof(a_var) == TYPE_DICTIONARY and str(a_var.get("name", "")) == VERSION_ASSET_NAME:
			ver_url = str(a_var.get("url", "")) if not tok.is_empty() else str(a_var.get("browser_download_url", ""))
			break
	if ver_url.is_empty():
		_finish_check_with_data({}, _pending_release_json, "http")
		return
	if _ver_http != null and is_instance_valid(_ver_http):
		_ver_http.queue_free()
	_ver_http = HTTPRequest.new()
	_ver_http.timeout = 15.0
	if not tok.is_empty():
		_ver_http.max_redirects = 0
	add_child(_ver_http)
	_ver_http.request_completed.connect(_on_ver_json_completed.bind(tok.is_empty()))
	var v_headers := PackedStringArray(["User-Agent: Umbrakar-Hollow-Updater"])
	if not tok.is_empty():
		v_headers.append("Authorization: Bearer " + tok)
		v_headers.append("Accept: application/octet-stream")
	var v_err := _ver_http.request(ver_url, v_headers)
	if v_err != OK:
		_finish_check_with_data({}, _pending_release_json, "http")


func _on_ver_json_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray, is_final_hop: bool) -> void:
	if _ver_http != null and is_instance_valid(_ver_http):
		_ver_http.queue_free()
		_ver_http = null
	if not is_final_hop and result == HTTPRequest.RESULT_SUCCESS and (response_code == 301 or response_code == 302 or response_code == 307):
		var loc := extract_redirect_location(headers)
		if not loc.is_empty():
			_ver_http = HTTPRequest.new()
			_ver_http.timeout = 15.0
			add_child(_ver_http)
			_ver_http.request_completed.connect(_on_ver_json_completed.bind(true))
			var err_redir := _ver_http.request(loc, PackedStringArray(["User-Agent: Umbrakar-Hollow-Updater"]))
			if err_redir == OK:
				return
			_ver_http.queue_free()
			_ver_http = null
		_finish_check_with_data({}, _pending_release_json, "http")
		return
	var ver_json: Dictionary = {}
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if typeof(parsed) == TYPE_DICTIONARY:
			ver_json = parsed
	_finish_check_with_data(ver_json, _pending_release_json, "http")


func _finish_check_with_data(ver_json: Dictionary, rel_json: Dictionary, backend: String) -> void:
	if _worker_thread != null and _worker_thread.is_started():
		_worker_thread.wait_to_finish()
		_worker_thread = null
	var local_info := get_local_build_info()
	var manifest := parse_release_manifest(ver_json, rel_json)
	last_manifest = manifest
	var remote_ver := str(manifest.get("version", ""))
	var remote_commit := str(manifest.get("commit", ""))
	var local_ver := str(local_info.get("version", GameConfig.BUILD_VERSION))
	var local_commit := str(local_info.get("commit", "local"))
	var has_update := is_remote_newer(local_ver, local_commit, remote_ver, remote_commit)
	var asset := pick_best_asset(manifest, is_installed_windows_app())
	var msg := ""
	if has_update:
		msg = "Neue Version verfügbar: %s (Build %s)" % [remote_ver, remote_commit if not remote_commit.is_empty() else "release"]
	elif not remote_ver.is_empty():
		msg = "Aktuell: %s (Build %s)" % [local_ver, local_commit]
	else:
		msg = "Release gefunden, aber keine Versionsnummer in version.json."
	last_result = {
		"ok": true,
		"backend": backend,
		"auth_needed": false,
		"has_update": has_update,
		"local_version": local_ver,
		"local_commit": local_commit,
		"remote_version": remote_ver,
		"remote_commit": remote_commit,
		"built_at": str(manifest.get("built_at", "")),
		"notes": str(manifest.get("notes", "")),
		"asset_name": str(asset.get("name", "")),
		"asset_size": int(asset.get("size", 0)),
		"release_url": GITHUB_RELEASE_URL,
		"message": msg,
	}
	is_checking = false
	status_text = msg
	check_finished.emit(last_result)
	state_changed.emit()


func _finish_check_error(err_msg: String, auth_needed: bool = false) -> void:
	if _worker_thread != null and _worker_thread.is_started():
		_worker_thread.wait_to_finish()
		_worker_thread = null
	var local_info := get_local_build_info()
	last_result = {
		"ok": false,
		"backend": "none",
		"auth_needed": auth_needed,
		"has_update": false,
		"local_version": str(local_info.get("version", GameConfig.BUILD_VERSION)),
		"local_commit": str(local_info.get("commit", "local")),
		"remote_version": "",
		"remote_commit": "",
		"built_at": "",
		"notes": "",
		"asset_name": "",
		"asset_size": 0,
		"release_url": GITHUB_RELEASE_URL,
		"message": err_msg,
	}
	is_checking = false
	status_text = err_msg
	check_finished.emit(last_result)
	state_changed.emit()


func download_and_apply_update() -> void:
	if is_checking or is_downloading:
		return
	var asset := pick_best_asset(last_manifest, is_installed_windows_app())
	if asset.is_empty():
		download_finished.emit(false, "", "Kein passendes Windows-Update-Paket im Release gefunden.")
		return
	_pending_asset_info = asset
	_dl_target_name = str(asset.get("name", EXE_ASSET_NAME))
	_dl_expected_bytes = int(asset.get("size", 0))
	_dl_expected_sha256 = str(asset.get("sha256", "")).to_lower()
	_dl_temp_dir = OS.get_temp_dir().path_join("umbrakar-update")
	DirAccess.make_dir_recursive_absolute(_dl_temp_dir)
	var dest_path := _dl_temp_dir.path_join(_dl_target_name)
	if FileAccess.file_exists(dest_path):
		DirAccess.remove_absolute(dest_path)

	is_downloading = true
	status_text = "Starte Download von %s…" % _dl_target_name
	download_progress.emit(0.0, 0, _dl_expected_bytes, status_text)
	state_changed.emit()
	set_process(true)

	var backend := str(last_result.get("backend", ""))
	var gh_exe := find_gh_executable()
	if backend == "gh" and not gh_exe.is_empty():
		_dl_poll_active = true
		if _worker_thread != null and _worker_thread.is_started():
			_worker_thread.wait_to_finish()
		_worker_thread = Thread.new()
		_worker_thread.start(_thread_download_via_gh.bind(gh_exe, _dl_target_name, _dl_temp_dir))
		return

	_dl_poll_active = false
	var tok := load_github_token()
	var dl_url := str(asset.get("api_url", "")) if not tok.is_empty() else str(asset.get("url", ""))
	if dl_url.is_empty():
		_finish_download_error("Keine Download-URL im Release gefunden.")
		return
	if _dl_http != null and is_instance_valid(_dl_http):
		_dl_http.queue_free()
	_dl_http = HTTPRequest.new()
	_dl_http.timeout = 600.0
	if not tok.is_empty():
		_dl_http.max_redirects = 0
	else:
		_dl_http.download_file = dest_path
	add_child(_dl_http)
	_dl_http.request_completed.connect(_on_download_http_completed.bind(dest_path, tok.is_empty()))
	var headers := PackedStringArray(["User-Agent: Umbrakar-Hollow-Updater"])
	if not tok.is_empty():
		headers.append("Authorization: Bearer " + tok)
		headers.append("Accept: application/octet-stream")
	var err := _dl_http.request(dl_url, headers)
	if err != OK:
		_finish_download_error("Download konnte nicht gestartet werden (Code %d)." % err)


func _thread_download_via_gh(gh_exe: String, asset_name: String, tmp_dir: String) -> void:
	var out: Array = []
	var code := OS.execute(
		gh_exe,
		["release", "download", RELEASE_TAG, "--repo", REPO_SLUG, "--pattern", asset_name, "--dir", tmp_dir, "--clobber"],
		out,
		true
	)
	var dest_path := tmp_dir.path_join(asset_name)
	call_deferred("_on_gh_download_finished", code == 0 and FileAccess.file_exists(dest_path), dest_path, str(out[0]) if not out.is_empty() else "")


func _on_gh_download_finished(ok: bool, dest_path: String, _log_txt: String) -> void:
	if _worker_thread != null and _worker_thread.is_started():
		_worker_thread.wait_to_finish()
		_worker_thread = null
	_dl_poll_active = false
	if not ok:
		_finish_download_error("Download über GitHub CLI (gh) fehlgeschlagen. Bitte im Browser prüfen.")
		return
	_verify_and_apply_download(dest_path)


func _on_download_http_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray, dest_path: String, is_final_hop: bool) -> void:
	if _dl_http != null and is_instance_valid(_dl_http):
		_dl_http.queue_free()
		_dl_http = null
	if not is_final_hop and result == HTTPRequest.RESULT_SUCCESS and (response_code == 301 or response_code == 302 or response_code == 307):
		var loc := extract_redirect_location(headers)
		if loc.is_empty():
			_finish_download_error("Download-Weiterleitung ohne Ziel-URL (HTTP %d)." % response_code)
			return
		_dl_http = HTTPRequest.new()
		_dl_http.timeout = 600.0
		_dl_http.download_file = dest_path
		add_child(_dl_http)
		_dl_http.request_completed.connect(_on_download_http_completed.bind(dest_path, true))
		var err_redir := _dl_http.request(loc, PackedStringArray(["User-Agent: Umbrakar-Hollow-Updater"]))
		if err_redir != OK:
			_finish_download_error("Download-Weiterleitung fehlgeschlagen (Code %d)." % err_redir)
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_finish_download_error("Download fehlgeschlagen (Result %d, HTTP %d)." % [result, response_code])
		return
	if not is_final_hop and not body.is_empty():
		var wf := FileAccess.open(dest_path, FileAccess.WRITE)
		if wf == null:
			_finish_download_error("Konnte Download-Datei nicht speichern: " + dest_path)
			return
		wf.store_buffer(body)
		wf.close()
	_verify_and_apply_download(dest_path)


func _verify_and_apply_download(dest_path: String) -> void:
	if not FileAccess.file_exists(dest_path):
		_finish_download_error("Heruntergeladene Datei wurde nicht gefunden.")
		return
	var f_chk := FileAccess.open(dest_path, FileAccess.READ)
	var f_sz := f_chk.get_length() if f_chk != null else 0
	if f_chk != null:
		f_chk.close()
	if f_sz < 1000000:
		_finish_download_error("Heruntergeladene Datei ist unerwartet klein (%d Bytes)." % f_sz)
		return
	if not _dl_expected_sha256.is_empty():
		var actual_sha := FileAccess.get_sha256(dest_path).to_lower()
		if actual_sha != _dl_expected_sha256:
			_finish_download_error("Prüfsumme (SHA-256) stimmt nicht überein – Update abgebrochen.")
			return

	download_progress.emit(100.0, f_sz, f_sz, "Download fertig (100 %).")
	if not can_self_update():
		is_downloading = false
		set_process(false)
		status_text = "Gespeichert unter: %s (Selbst-Update nur in Windows-.exe aktiv)." % dest_path
		download_finished.emit(true, dest_path, "")
		state_changed.emit()
		return

	var mode := str(_pending_asset_info.get("mode", "portable"))
	var current_exe := OS.get_executable_path()
	var target_exe := current_exe
	var pid := OS.get_process_id()
	var script_txt := build_windows_update_script(mode, dest_path, current_exe, pid, target_exe)
	var script_path := OS.get_temp_dir().path_join("umbrakar_apply_update.cmd")
	var sf := FileAccess.open(script_path, FileAccess.WRITE)
	if sf == null:
		_finish_download_error("Konnte Update-Skript nicht schreiben: " + script_path)
		return
	sf.store_string(script_txt)
	sf.close()

	is_downloading = false
	set_process(false)
	status_text = "Spiel wird kurz geschlossen, aktualisiert und neu gestartet…"
	download_finished.emit(true, dest_path, "")
	state_changed.emit()
	var win_script := script_path.replace("/", "\\")
	OS.create_process("cmd.exe", ["/C", "call", win_script], false)
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(0)


func _finish_download_error(err_msg: String) -> void:
	is_downloading = false
	_dl_poll_active = false
	set_process(false)
	if _dl_http != null and is_instance_valid(_dl_http):
		_dl_http.queue_free()
		_dl_http = null
	status_text = err_msg
	download_finished.emit(false, "", err_msg)
	state_changed.emit()


func _measure_temp_download_bytes(tmp_dir: String, target_name: String) -> int:
	var best_sz := 0
	var da := DirAccess.open(tmp_dir)
	if da == null:
		return 0
	da.list_dir_begin()
	var nm := da.get_next()
	while not nm.is_empty():
		if not da.current_is_dir() and (nm == target_name or nm.begins_with(target_name) or nm.ends_with(".tmp")):
			var fp := tmp_dir.path_join(nm)
			var f := FileAccess.open(fp, FileAccess.READ)
			if f != null:
				best_sz = maxi(best_sz, f.get_length())
				f.close()
		nm = da.get_next()
	da.list_dir_end()
	return best_sz
