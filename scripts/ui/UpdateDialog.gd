extends Control

## Auto-Update-Dialog fuer Umbrakar: Hollow (v0.45.0).
## Zeigt installierte vs. neueste GitHub-Release-Version, Fortschrittsbalken,
## Release-Notizen sowie optionalen lokalen Token fuer das private Repo.

@onready var local_version_label: Label = %LocalVersionLabel
@onready var remote_version_label: Label = %RemoteVersionLabel
@onready var status_label: Label = %UpdateStatusLabel
@onready var progress_bar: ProgressBar = %UpdateProgressBar
@onready var notes_label: Label = %ReleaseNotesLabel
@onready var check_button: Button = %CheckUpdatesButton
@onready var install_button: Button = %InstallUpdateButton
@onready var browser_button: Button = %OpenReleaseButton
@onready var close_button: Button = %CloseUpdateButton

@onready var token_toggle_button: Button = %TokenToggleButton
@onready var token_box: Control = %TokenBox
@onready var token_input: LineEdit = %TokenLineEdit
@onready var token_save_button: Button = %SaveTokenButton
@onready var token_clear_button: Button = %ClearTokenButton
@onready var token_hint_label: Label = %TokenHintLabel

var _token_panel_open: bool = false


func _ready() -> void:
	check_button.pressed.connect(_on_check_pressed)
	install_button.pressed.connect(_on_install_pressed)
	browser_button.pressed.connect(func(): AutoUpdater.open_release_page())
	close_button.pressed.connect(close_dialog)
	token_toggle_button.pressed.connect(_on_toggle_token_box)
	token_save_button.pressed.connect(_on_save_token_pressed)
	token_clear_button.pressed.connect(_on_clear_token_pressed)

	AutoUpdater.check_started.connect(_refresh_ui)
	AutoUpdater.check_finished.connect(_on_check_finished)
	AutoUpdater.download_progress.connect(_on_download_progress)
	AutoUpdater.download_finished.connect(_on_download_finished)
	AutoUpdater.state_changed.connect(_refresh_ui)

	token_box.visible = false
	_refresh_ui()


func open_dialog() -> void:
	visible = true
	_refresh_ui()
	if AutoUpdater.last_result.is_empty() and not AutoUpdater.is_checking and not AutoUpdater.is_downloading:
		if DisplayServer.get_name() != "headless":
			AutoUpdater.check_for_updates(false)


func close_dialog() -> void:
	visible = false


func set_progress_preview(pct: float, txt: String) -> void:
	progress_bar.visible = true
	progress_bar.value = clampf(pct, 0.0, 100.0)
	status_label.text = txt


func _refresh_ui() -> void:
	var local_info := AutoUpdater.get_local_build_info()
	var loc_ver := str(local_info.get("version", GameConfig.BUILD_VERSION))
	var loc_sha := str(local_info.get("commit", "local"))
	local_version_label.text = "Installiert: %s  ·  Build %s" % [loc_ver, loc_sha]

	var res := AutoUpdater.last_result
	var rem_ver := str(res.get("remote_version", ""))
	var rem_sha := str(res.get("remote_commit", ""))
	var asset_nm := str(res.get("asset_name", ""))
	var asset_sz := int(res.get("asset_size", 0))
	var has_update := bool(res.get("has_update", false))
	var ok_check := bool(res.get("ok", false))
	var auth_needed := bool(res.get("auth_needed", false))

	if AutoUpdater.is_checking:
		remote_version_label.text = "Neueste Version: Wird geprüft…"
		progress_bar.visible = true
		progress_bar.indeterminate = true
	elif AutoUpdater.is_downloading:
		progress_bar.visible = true
		progress_bar.indeterminate = false
		if not rem_ver.is_empty():
			remote_version_label.text = "Lade Version: %s (%s)" % [rem_ver, asset_nm]
	elif not rem_ver.is_empty():
		var mb_txt := (" · %.1f MB" % (float(asset_sz) / 1048576.0)) if asset_sz > 0 else ""
		var sha_txt := (" · Build %s" % rem_sha) if not rem_sha.is_empty() else ""
		remote_version_label.text = "Neueste Version: %s%s%s" % [rem_ver, sha_txt, mb_txt]
		progress_bar.indeterminate = false
		if not progress_bar.visible or progress_bar.value <= 0.0:
			progress_bar.visible = false
	else:
		remote_version_label.text = "Neueste Version: Noch keine Release-Daten"
		progress_bar.indeterminate = false
		progress_bar.visible = false

	status_label.text = AutoUpdater.status_text
	if has_update:
		status_label.add_theme_color_override("font_color", Color("#F5D07E"))
	elif ok_check:
		status_label.add_theme_color_override("font_color", Color("#8BE0A8"))
	elif auth_needed or (not res.is_empty() and not ok_check):
		status_label.add_theme_color_override("font_color", Color("#F2AE88"))
	else:
		status_label.add_theme_color_override("font_color", Color("#B9CBD9"))

	var notes := str(res.get("notes", "")).strip_edges()
	if not notes.is_empty():
		notes_label.text = notes
	elif has_update:
		notes_label.text = "Neues Release steht bereit. Beim Klick auf „JETZT UPDATEN & NEUSTARTEN“ schließt sich das Spiel kurz, installiert die neue Version und startet direkt wieder."
	else:
		notes_label.text = "Über das rollende GitHub-Release („latest“) werden sowohl das Setup-Paket als auch die portable Windows-.exe bereitgestellt."

	var busy := AutoUpdater.is_checking or AutoUpdater.is_downloading
	check_button.disabled = busy
	var has_asset := not AutoUpdater.pick_best_asset(AutoUpdater.last_manifest, AutoUpdater.is_installed_windows_app()).is_empty()
	install_button.disabled = busy or not has_asset
	if has_update:
		install_button.text = "JETZT UPDATEN & NEUSTARTEN"
	elif has_asset:
		install_button.text = "AKTUELLE VERSION NEU LADEN"
	else:
		install_button.text = "JETZT UPDATEN & NEUSTARTEN"

	if auth_needed and not _token_panel_open:
		_token_panel_open = true
		token_box.visible = true

	var has_tok := AutoUpdater.has_github_token()
	token_hint_label.text = (
		"Lokaler Token gespeichert (user://updater_config.json). Nicht nötig, wenn GitHub CLI (gh) angemeldet ist."
		if has_tok
		else "Nicht nötig, wenn GitHub CLI (gh) auf Windows bereits angemeldet ist."
	)
	token_clear_button.disabled = not has_tok


func _on_check_pressed() -> void:
	AutoUpdater.check_for_updates(false)


func _on_install_pressed() -> void:
	AutoUpdater.download_and_apply_update()


func _on_check_finished(_result: Dictionary) -> void:
	_refresh_ui()


func _on_download_progress(pct: float, _downloaded_bytes: int, _total_bytes: int, txt: String) -> void:
	progress_bar.visible = true
	progress_bar.indeterminate = false
	progress_bar.value = pct
	status_label.text = txt


func _on_download_finished(ok: bool, _file_path: String, err_msg: String) -> void:
	if ok:
		progress_bar.visible = true
		progress_bar.value = 100.0
	else:
		progress_bar.visible = false
		if not err_msg.is_empty():
			status_label.text = err_msg
	_refresh_ui()


func _on_toggle_token_box() -> void:
	_token_panel_open = not _token_panel_open
	token_box.visible = _token_panel_open


func _on_save_token_pressed() -> void:
	var raw := token_input.text.strip_edges()
	if raw.is_empty():
		token_hint_label.text = "Bitte zuerst einen gültigen Token eingeben."
		return
	if AutoUpdater.save_github_token(raw):
		token_input.text = ""
		token_hint_label.text = "Token lokal gespeichert. Starte Update-Prüfung…"
		_refresh_ui()
		AutoUpdater.check_for_updates(false)


func _on_clear_token_pressed() -> void:
	AutoUpdater.save_github_token("")
	token_input.text = ""
	_refresh_ui()
