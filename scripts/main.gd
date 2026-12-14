extends Node2D

const FLOOR_Y := 548.0
const WORLD_W := 1280.0
const WORLD_H := 720.0

var player := Vector2(350, FLOOR_Y)
var enemy := Vector2(920, FLOOR_Y)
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
var clock := 0.0
var player_hit_flash := 0.0
var enemy_hit_flash := 0.0
var player_attack_anim := 0.0
var enemy_attack_anim := 0.0
var heal_particles: Array[Dictionary] = []
var hud: CanvasLayer
var hp_label: Label
var enemy_label: Label
var status: Label
var wave_label: Label

func _ready() -> void:
    _input_setup()
    _build_hud()
    _refresh()
    queue_redraw()

func _input_setup() -> void:
    var mappings := [
        ["left", KEY_A], ["left", KEY_LEFT],
        ["right", KEY_D], ["right", KEY_RIGHT],
        ["jump", KEY_SPACE], ["punch", KEY_J],
        ["kick", KEY_K], ["block", KEY_L], ["restart", KEY_R]
    ]
    for pair in mappings:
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

    var top_panel := Panel.new()
    top_panel.position = Vector2(24, 18)
    top_panel.size = Vector2(1232, 92)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.025, 0.035, 0.065, 0.88)
    panel_style.border_color = Color(0.25, 0.34, 0.52, 0.9)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(16)
    top_panel.add_theme_stylebox_override("panel", panel_style)
    root.add_child(top_panel)

    var title := Label.new()
    title.text = "STICK WARRIORS"
    title.position = Vector2(48, 25)
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
    root.add_child(title)

    hp_label = Label.new()
    hp_label.position = Vector2(48, 62)
    hp_label.add_theme_font_size_override("font_size", 17)
    hp_label.add_theme_color_override("font_color", Color(0.45, 0.9, 0.72))
    root.add_child(hp_label)

    enemy_label = Label.new()
    enemy_label.position = Vector2(930, 62)
    enemy_label.add_theme_font_size_override("font_size", 17)
    enemy_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42))
    root.add_child(enemy_label)

    wave_label = Label.new()
    wave_label.text = "ARENA INFINITA"
    wave_label.position = Vector2(520, 40)
    wave_label.size = Vector2(240, 32)
    wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    wave_label.add_theme_font_size_override("font_size", 19)
    wave_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38))
    root.add_child(wave_label)

    status = Label.new()
    status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    status.position = Vector2(-300, 125)
    status.size = Vector2(600, 48)
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.add_theme_font_size_override("font_size", 27)
    status.add_theme_color_override("font_color", Color(1.0, 0.83, 0.42))
    root.add_child(status)

    _button(root, "◀", Vector2(28, 610), "left", Color(0.13, 0.22, 0.36))
    _button(root, "▶", Vector2(112, 610), "right", Color(0.13, 0.22, 0.36))
    _button(root, "PULO", Vector2(218, 610), "jump", Color(0.16, 0.31, 0.48))
    _button(root, "DEFESA", Vector2(940, 610), "block", Color(0.28, 0.24, 0.42))
    _button(root, "SOCO", Vector2(1040, 610), "punch", Color(0.52, 0.19, 0.2))
    _button(root, "CHUTE", Vector2(1140, 610), "kick", Color(0.62, 0.31, 0.13))

func _button(root: Control, caption: String, pos: Vector2, action: String, tint: Color) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = Vector2(76, 66) if caption in ["◀", "▶"] else Vector2(94, 66)
    b.add_theme_font_size_override("font_size", 17)
    var normal := StyleBoxFlat.new()
    normal.bg_color = tint
    normal.border_color = tint.lightened(0.35)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(14)
    normal.shadow_color = Color(0, 0, 0, 0.35)
    normal.shadow_size = 5
    normal.shadow_offset = Vector2(0, 3)
    b.add_theme_stylebox_override("normal", normal)
    var pressed := normal.duplicate()
    pressed.bg_color = tint.lightened(0.2)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_color_override("font_color", Color(1, 1, 1))
    b.button_down.connect(func(): Input.action_press(action))
    b.button_up.connect(func(): Input.action_release(action))
    root.add_child(b)

func _process(delta: float) -> void:
    clock += delta
    player_hit_flash = maxf(0.0, player_hit_flash - delta)
    enemy_hit_flash = maxf(0.0, enemy_hit_flash - delta)
    player_attack_anim = maxf(0.0, player_attack_anim - delta * 3.5)
    enemy_attack_anim = maxf(0.0, enemy_attack_anim - delta * 2.5)
    for i in range(heal_particles.size() - 1, -1, -1):
        heal_particles[i].life -= delta
        heal_particles[i].pos.y -= 35.0 * delta
        if heal_particles[i].life <= 0.0:
            heal_particles.remove_at(i)

    if game_over:
        if Input.is_action_just_pressed("restart"):
            _restart()
        queue_redraw()
        return

    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    kick_cooldown = maxf(0.0, kick_cooldown - delta)
    enemy_cooldown = maxf(0.0, enemy_cooldown - delta)

    var direction := float(Input.is_action_pressed("right")) - float(Input.is_action_pressed("left"))
    player.x = clampf(player.x + direction * 360.0 * delta, 75.0, 1205.0)

    jump_velocity += 1550.0 * delta
    player.y += jump_velocity * delta
    if player.y >= FLOOR_Y:
        player.y = FLOOR_Y
        jump_velocity = 0.0
    if Input.is_action_just_pressed("jump") and is_zero_approx(jump_velocity):
        jump_velocity = -650.0

    blocking = Input.is_action_pressed("block")
    if Input.is_action_just_pressed("punch") and attack_cooldown <= 0.0:
        _attack(18.0, 112.0)
        attack_cooldown = 0.34
        player_attack_anim = 1.0
    if Input.is_action_just_pressed("kick") and kick_cooldown <= 0.0:
        _attack(27.0, 145.0)
        kick_cooldown = 0.62
        player_attack_anim = 1.0

    var dx := player.x - enemy.x
    if absf(dx) > 78.0:
        enemy.x += signf(dx) * (125.0 + minf(float(enemy_level) * 3.0, 100.0)) * delta
    elif enemy_cooldown <= 0.0:
        enemy_cooldown = maxf(0.52, 1.2 - float(enemy_level) * 0.012)
        enemy_attack_anim = 1.0
        player_hit_flash = 0.16
        player_hp -= (8.0 + minf(float(enemy_level) * 0.55, 14.0)) * (0.22 if blocking else 1.0)
        if player_hp <= 0.0:
            player_hp = 0.0
            game_over = true
            status.text = "FIM DE JOGO  •  %d VITÓRIAS  •  TOQUE R PARA RECOMEÇAR" % defeated

    _refresh()
    queue_redraw()

func _attack(damage: float, reach: float) -> void:
    if absf(enemy.x - player.x) <= reach:
        enemy_hp -= damage
        enemy_hit_flash = 0.18
        if enemy_hp <= 0.0:
            defeated += 1
            enemy_level += 1
            enemy_hp = 70.0 + minf(float(enemy_level - 1) * 8.0, 180.0)
            enemy = Vector2(930.0 if defeated % 2 == 0 else 900.0, FLOOR_Y)
            player_hp = minf(100.0, player_hp + 12.0)
            heal_particles.append({"pos": player + Vector2(0, -135), "life": 1.0})
            status.text = "INIMIGO DERROTADO  •  +12 VIDA"
            get_tree().create_timer(1.0).timeout.connect(func():
                if not game_over:
                    status.text = ""
            )

func _refresh() -> void:
    hp_label.text = "VIDA  %03d / 100     •     DERROTADOS  %03d" % [int(player_hp), defeated]
    enemy_label.text = "OPONENTE %02d     •     %03d HP" % [enemy_level, int(maxf(0.0, enemy_hp))]
    wave_label.text = "ONDA  %02d" % (defeated + 1)

func _restart() -> void:
    player = Vector2(350, FLOOR_Y)
    enemy = Vector2(920, FLOOR_Y)
    player_hp = 100.0
    enemy_hp = 70.0
    enemy_level = 1
    defeated = 0
    enemy_cooldown = 0.0
    game_over = false
    status.text = ""
    _refresh()

func _draw() -> void:
    # Atmospheric arena: layered skyline, moonlight, spotlights and floor grid.
    draw_rect(Rect2(0, 0, WORLD_W, WORLD_H), Color(0.025, 0.035, 0.075))
    draw_circle(Vector2(1030, 190), 94, Color(0.45, 0.56, 0.78, 0.07))
    draw_circle(Vector2(1030, 190), 68, Color(0.72, 0.78, 0.91, 0.13))
    draw_circle(Vector2(1030, 190), 49, Color(0.82, 0.86, 0.96, 0.88))
    for i in range(18):
        var sx := float((i * 173 + 41) % 1260)
        var sy := float((i * 71 + 28) % 320)
        draw_circle(Vector2(sx, sy), 1.4 if i % 3 == 0 else 0.8, Color(0.78, 0.86, 1.0, 0.55))

    _draw_buildings(0.16, 355.0, Color(0.055, 0.075, 0.13))
    _draw_buildings(0.30, 415.0, Color(0.075, 0.095, 0.16))
    draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(0, 420), Vector2(420, 548), Vector2(0, 548)]), Color(0.16, 0.22, 0.34, 0.08))
    draw_polygon(PackedVector2Array([Vector2(1280, 0), Vector2(1280, 420), Vector2(860, 548), Vector2(1280, 548)]), Color(0.16, 0.22, 0.34, 0.08))

    draw_rect(Rect2(0, 430, WORLD_W, 290), Color(0.045, 0.055, 0.09))
    draw_rect(Rect2(0, FLOOR_Y + 5, WORLD_W, 172), Color(0.025, 0.033, 0.055))
    draw_line(Vector2(0, FLOOR_Y + 5), Vector2(WORLD_W, FLOOR_Y + 5), Color(0.36, 0.48, 0.68, 0.85), 3.0)
    for i in range(17):
        var x := float(i) * 80.0
        draw_line(Vector2(x, FLOOR_Y + 8), Vector2(x - 45, 720), Color(0.18, 0.25, 0.38, 0.32), 1.0)
    for j in range(1, 5):
        var y := FLOOR_Y + 8 + float(j * j) * 8.0
        draw_line(Vector2(0, y), Vector2(WORLD_W, y), Color(0.18, 0.25, 0.38, 0.28), 1.0)

    _draw_spotlight(Vector2(260, 0), Vector2(410, FLOOR_Y), Color(0.24, 0.56, 0.95, 0.045))
    _draw_spotlight(Vector2(1080, 0), Vector2(900, FLOOR_Y), Color(0.95, 0.22, 0.2, 0.035))
    _draw_shadow(player, 0.8)
    _draw_shadow(enemy, 0.8)
    _fighter(player, Color(0.22, 0.66, 1.0), true)
    if not game_over:
        _fighter(enemy, Color(0.96, 0.25, 0.22), false)
    for particle in heal_particles:
        draw_circle(particle.pos, 5.0 * particle.life, Color(0.35, 1.0, 0.66, particle.life))
        draw_string(ThemeDB.fallback_font, particle.pos + Vector2(8, -8), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.5, 1.0, 0.7, particle.life))

    # Subtle vignette framing.
    draw_rect(Rect2(0, 0, WORLD_W, 12), Color(0, 0, 0, 0.35))
    draw_rect(Rect2(0, 708, WORLD_W, 12), Color(0, 0, 0, 0.35))

func _draw_buildings(parallax: float, base_y: float, tint: Color) -> void:
    for i in range(13):
        var w := 54.0 + float((i * 37) % 55)
        var h := 80.0 + float((i * 53) % 155)
        var x := float(i) * 108.0 - 20.0
        var y := base_y - h
        draw_rect(Rect2(x, y, w, h), tint)
        draw_rect(Rect2(x + 5, y + 8, w - 10, 3), tint.lightened(0.18))
        for row in range(3):
            for col in range(2):
                var wx := x + 12.0 + float(col) * 22.0
                var wy := y + 18.0 + float(row) * 24.0
                if wy < base_y - 8:
                    draw_rect(Rect2(wx, wy, 7, 10), Color(0.72, 0.61, 0.34, 0.23))

func _draw_spotlight(origin: Vector2, target: Vector2, tint: Color) -> void:
    var side := Vector2(target.x - origin.x, target.y - origin.y).normalized().orthogonal() * 125.0
    draw_polygon(PackedVector2Array([origin, target + side, target - side]), tint)

func _draw_shadow(pos: Vector2, alpha: float) -> void:
    draw_set_transform(pos + Vector2(0, 5), 0.0, Vector2(1.0, 0.22))
    draw_circle(Vector2.ZERO, 43, Color(0.0, 0.0, 0.0, 0.48 * alpha))
    draw_set_transform(Vector2.ZERO)

func _fighter(pos: Vector2, tint: Color, is_player: bool) -> void:
    var moving := absf(Input.get_axis("left", "right")) > 0.1 if is_player else absf(enemy.x - player.x) > 85.0
    var bob := sin(clock * (11.0 if moving else 3.0) + (0.0 if is_player else 1.2)) * (4.0 if moving else 1.5)
    var p := pos + Vector2(0, bob)
    var facing := 1.0 if (enemy.x >= player.x if is_player else player.x >= enemy.x) else -1.0
    var attack := player_attack_anim if is_player else enemy_attack_anim
    var flash := player_hit_flash if is_player else enemy_hit_flash
    var body_color := Color(1.0, 1.0, 1.0) if flash > 0.0 else tint
    var head := p + Vector2(0, -116)
    var lean := attack * 10.0 * facing
    var shoulder := p + Vector2(lean, -77)
    var hip := p + Vector2(-lean * 0.25, -39)
    var stride := sin(clock * 10.0 + (0.0 if is_player else 1.8)) * (12.0 if moving else 2.0)

    draw_circle(head, 22, Color(0.012, 0.018, 0.03, 0.5))
    draw_circle(head, 19, Color(0.86, 0.9, 0.98))
    draw_arc(head + Vector2(0, -1), 19, PI, TAU, 24, body_color.lightened(0.15), 5.0, true)
    draw_circle(head + Vector2(7 * facing, -2), 2.2, Color(0.08, 0.1, 0.15))
    draw_line(shoulder, hip, body_color, 17.0, true)
    draw_line(shoulder + Vector2(-2, 3), hip + Vector2(-2, 0), body_color.lightened(0.28), 3.0, true)

    var rear_arm := shoulder + Vector2(-22 * facing, 5)
    var rear_elbow := rear_arm + Vector2(-18 * facing, 18)
    var rear_hand := rear_elbow + Vector2(-12 * facing, 16)
    draw_line(rear_arm, rear_elbow, body_color.darkened(0.12), 10.0, true)
    draw_line(rear_elbow, rear_hand, body_color, 9.0, true)
    draw_circle(rear_hand, 6.5, Color(0.86, 0.9, 0.98))

    var front_arm := shoulder + Vector2(18 * facing, 1)
    var front_elbow := front_arm + Vector2((26.0 + attack * 32.0) * facing, -8.0 - attack * 8.0)
    var front_hand := front_elbow + Vector2((18.0 + attack * 42.0) * facing, 2.0)
    if blocking:
        front_elbow = front_arm + Vector2(16 * facing, -24)
        front_hand = front_elbow + Vector2(4 * facing, -22)
    draw_line(front_arm, front_elbow, body_color, 11.0, true)
    draw_line(front_elbow, front_hand, body_color, 10.0, true)
    draw_circle(front_hand, 7.0, Color(0.88, 0.92, 1.0))
    if attack > 0.35:
        draw_arc(front_hand, 28.0 + attack * 12.0, -0.8, 0.8, 16, Color(1.0, 0.82, 0.38, attack), 4.0, true)

    var left_hip := hip + Vector2(-5, 0)
    var right_hip := hip + Vector2(5, 0)
    var left_knee := left_hip + Vector2(-12 + stride, 22)
    var right_knee := right_hip + Vector2(12 - stride, 22)
    var left_foot := left_knee + Vector2(-8 + stride * 0.4, 22)
    var right_foot := right_knee + Vector2(10 - stride * 0.4, 22)
    draw_line(left_hip, left_knee, body_color.darkened(0.12), 12.0, true)
    draw_line(left_knee, left_foot, body_color, 11.0, true)
    draw_line(right_hip, right_knee, body_color, 12.0, true)
    draw_line(right_knee, right_foot, body_color.darkened(0.12), 11.0, true)
    draw_line(left_foot, left_foot + Vector2(12, 1), Color(0.06, 0.08, 0.13), 8.0, true)
    draw_line(right_foot, right_foot + Vector2(12, 1), Color(0.06, 0.08, 0.13), 8.0, true)
    draw_circle(hip, 8, body_color)

    # Colored energy ring under each fighter helps readability on a small screen.
    draw_arc(pos + Vector2(0, 7), 32, 0.1, PI - 0.1, 28, Color(tint.r, tint.g, tint.b, 0.45), 2.0, true)
