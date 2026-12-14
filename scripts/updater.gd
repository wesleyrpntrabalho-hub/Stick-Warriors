extends Node

# Downloads the latest Godot resource pack published by the repository's
# Android APK workflow. This updates game scripts and assets without reinstalling.
const RELEASE_API := "https://api.github.com/repos/wesleyrpntrabalho-hub/Stick-Warriors/releases/latest"
const PATCH_URL := "https://github.com/wesleyrpntrabalho-hub/Stick-Warriors/releases/latest/download/patch.pck"
const VERSION_FILE := "user://game_version.txt"
const PATCH_FILE := "user://latest_patch.pck"

var request_node: HTTPRequest
var latest_version := ""
var downloading_patch := false

func _ready() -> void:
    if OS.has_feature("editor"):
        return
    request_node = HTTPRequest.new()
    request_node.timeout = 30.0
    request_node.max_redirects = 12
    add_child(request_node)
    request_node.request_completed.connect(_on_request_completed)
    var headers := PackedStringArray([
        "Accept: application/vnd.github+json",
        "User-Agent: Stick-Warriors-Android"
    ])
    var error := request_node.request(RELEASE_API, headers)
    if error != OK:
        push_warning("Stick Warriors updater: não foi possível consultar atualizações.")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    if downloading_patch:
        _on_patch_downloaded(result, response_code)
    else:
        _on_release_info_received(result, response_code, body)

func _on_release_info_received(result: int, response_code: int, body: PackedByteArray) -> void:
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        push_warning("Stick Warriors updater: consulta de versão indisponível.")
        return
    var payload = JSON.parse_string(body.get_string_from_utf8())
    if typeof(payload) != TYPE_DICTIONARY:
        return
    latest_version = str(payload.get("tag_name", ""))
    if latest_version.is_empty() or latest_version == _read_installed_version():
        return
    request_node.download_file = PATCH_FILE
    downloading_patch = true
    var error := request_node.request(PATCH_URL, PackedStringArray(["User-Agent: Stick-Warriors-Android"]))
    if error != OK:
        downloading_patch = false
        request_node.download_file = ""
        push_warning("Stick Warriors updater: não foi possível iniciar o download.")

func _on_patch_downloaded(result: int, response_code: int) -> void:
    downloading_patch = false
    request_node.download_file = ""
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        push_warning("Stick Warriors updater: download da atualização falhou.")
        return
    if not ProjectSettings.load_resource_pack(PATCH_FILE, true):
        push_warning("Stick Warriors updater: pacote de atualização inválido.")
        return
    var version_file := FileAccess.open(VERSION_FILE, FileAccess.WRITE)
    if version_file:
        version_file.store_string(latest_version)
        version_file.close()
    await get_tree().create_timer(0.25).timeout
    get_tree().reload_current_scene()

func _read_installed_version() -> String:
    if not FileAccess.file_exists(VERSION_FILE):
        return ""
    var file := FileAccess.open(VERSION_FILE, FileAccess.READ)
    if file == null:
        return ""
    var value := file.get_as_text().strip_edges()
    file.close()
    return value
