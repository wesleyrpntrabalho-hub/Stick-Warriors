extends Node2D

const FLOOR_Y := 545.0
var player := Vector2(360, FLOOR_Y)
var enemy := Vector2(900, FLOOR_Y)
var player_hp := 100.0
var enemy_hp := 70.0
var enemy_level := 1
var defeated := 0
var enemy_cooldown := 0.0
var attack_cooldown := 0.0
var kick_cooldown := 0.0
var jump_velocity := 0.0
var blocking := false
var game_over := false
var hud: CanvasLayer
var hp_label: Label
var enemy_label: Label
var status: Label

func _ready() -> void:
    _input_setup()
    _build_hud()
    queue_redraw()

func _input_setup() -> void:
    for pair in [["left", KEY_A], ["left", KEY_LEFT], ["right", KEY_D], ["right", KEY_RIGHT], ["jump", KEY_SPACE], ["punch", KEY_J], ["kick", KEY_K], ["block", KEY_L], ["restart", KEY_R]]:
        if not InputMap.has_action(pair[0]):
            InputMap.add_action(pair[0])
        var key := InputEventKey.new()
        key.physical_keycode = pair[1]
        InputMap.action_add_event(pair[0], key)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)
    var title := Label.new()
    title.text = "STICK WARRIORS  |  ENDLESS BATTLE"
    title.position = Vector2(28, 18)
    title.add_theme_font_size_override("font_size", 24)
    root.add_child(title)
    hp_label = Label.new()
    hp_label.position = Vector2(28, 58)
    hp_label.add_theme_font_size_override("font_size", 20)
    root.add_child(hp_label)
    enemy_label = Label.new()
    enemy_label.position = Vector2(900, 58)
    enemy_label.add_theme_font_size_override("font_size", 20)
    root.add_child(enemy_label)
    status = Label.new()
    status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    status.position = Vector2(-250, 112)
    status.size = Vector2(500, 48)
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.add_theme_font_size_override("font_size", 24)
    root.add_child(status)
    _button(root, "PULO", Vector2(25, 585), "jump")
    _button(root, "SOCO", Vector2(890, 585), "punch")
    _button(root, "CHUTE", Vector2(990, 585), "kick")
    _button(root, "DEFESA", Vector2(1090, 585), "block")

func _button(root: Control, caption: String, pos: Vector2, action: String) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = Vector2(90, 68)
    b.add_theme_font_size_override("font_size", 17)
    b.button_down.connect(func(): Input.action_press(action))
    b.button_up.connect(func(): Input.action_release(action))
    root.add_child(b)

func _process(delta: float) -> void:
    if game_over:
        if Input.is_action_just_pressed("restart"):
            _restart()
        _refresh()
        queue_redraw()
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    kick_cooldown = maxf(0.0, kick_cooldown - delta)
    enemy_cooldown = maxf(0.0, enemy_cooldown - delta)
    var direction := float(Input.is_action_pressed("right")) - float(Input.is_action_pressed("left"))
    player.x = clampf(player.x + direction * 340.0 * delta, 70.0, 1210.0)
    jump_velocity += 1500.0 * delta
    player.y += jump_velocity * delta
    if player.y >= FLOOR_Y:
        player.y = FLOOR_Y
        jump_velocity = 0.0
    if Input.is_action_just_pressed("jump") and is_zero_approx(jump_velocity):
        jump_velocity = -620.0
    blocking = Input.is_action_pressed("block")
    if Input.is_action_just_pressed("punch") and attack_cooldown <= 0.0:
        _attack(18.0, 95.0)
        attack_cooldown = 0.35
    if Input.is_action_just_pressed("kick") and kick_cooldown <= 0.0:
        _attack(26.0, 125.0)
        kick_cooldown = 0.62
    var dx := player.x - enemy.x
    if absf(dx) > 70.0:
        enemy.x += signf(dx) * (115.0 + minf(float(enemy_level) * 3.0, 90.0)) * delta
    elif enemy_cooldown <= 0.0:
        enemy_cooldown = maxf(0.55, 1.25 - float(enemy_level) * 0.015)
        player_hp -= (9.0 + minf(float(enemy_level) * 0.5, 12.0)) * (0.25 if blocking else 1.0)
        if player_hp <= 0.0:
            player_hp = 0.0
            game_over = true
            status.text = "FIM DE JOGO — DERROTADOS: %d — PRESSIONE R" % defeated
    _refresh()
    queue_redraw()

func _attack(damage: float, reach: float) -> void:
    if absf(enemy.x - player.x) <= reach:
        enemy_hp -= damage
        if enemy_hp <= 0.0:
            defeated += 1
            enemy_level += 1
            enemy_hp = 70.0 + minf(float(enemy_level - 1) * 8.0, 150.0)
            enemy = Vector2(930.0 if defeated % 2 == 0 else 900.0, FLOOR_Y)
            player_hp = minf(100.0, player_hp + 12.0)
            status.text = "VITÓRIA! PRÓXIMO DESAFIANTE"
            get_tree().create_timer(1.2).timeout.connect(func(): status.text = "")

func _refresh() -> void:
    hp_label.text = "SUA VIDA: %d   |   DERROTADOS: %d" % [int(player_hp), defeated]
    enemy_label.text = "INIMIGO %d: %d HP" % [enemy_level, int(maxf(0.0, enemy_hp))]

func _restart() -> void:
    player = Vector2(360, FLOOR_Y)
    enemy = Vector2(900, FLOOR_Y)
    player_hp = 100.0
    enemy_hp = 70.0
    enemy_level = 1
    defeated = 0
    game_over = false
    status.text = ""

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color(0.035, 0.045, 0.09))
    draw_rect(Rect2(0, 390, 1280, 330), Color(0.07, 0.085, 0.13))
    draw_rect(Rect2(0, FLOOR_Y + 8, 1280, 175), Color(0.045, 0.055, 0.08))
    draw_line(Vector2(0, FLOOR_Y + 8), Vector2(1280, FLOOR_Y + 8), Color(0.32, 0.36, 0.46), 3.0)
    _fighter(player, Color(0.18, 0.65, 1.0))
    if not game_over:
        _fighter(enemy, Color(0.95, 0.24, 0.2))

func _fighter(pos: Vector2, tint: Color) -> void:
    var head := pos + Vector2(0, -112)
    draw_circle(head, 19, Color(0.82, 0.86, 0.94))
    draw_arc(head + Vector2(0, -2), 19, PI, TAU, 16, tint.darkened(0.2), 7.0)
    draw_line(pos + Vector2(0, -76), pos + Vector2(0, -34), tint, 17.0)
    draw_line(pos + Vector2(0, -70), pos + Vector2(30, -48), tint, 11.0)
    draw_line(pos + Vector2(0, -70), pos + Vector2(-28, -45), tint, 11.0)
    draw_line(pos + Vector2(0, -34), pos + Vector2(-15, 0), tint.darkened(0.15), 13.0)
    draw_line(pos + Vector2(0, -34), pos + Vector2(18, 0), tint.darkened(0.15), 13.0)
