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
var special_cooldown := 0.0
var special_anim := 0.0
var jump_velocity := 0.0
var blocking := false
var crouching := false
var game_over := false
var clock := 0.0
var player_hit_flash := 0.0
var enemy_hit_flash := 0.0
var player_attack_anim := 0.0
var enemy_attack_anim := 0.0
var player_attack_type := 0
var enemy_attack_type := 0
var player_recoil := 0.0
var enemy_recoil := 0.0
var heal_particles: Array[Dictionary] = []
var health_drops: Array[Dictionary] = []
var hit_particles: Array[Dictionary] = []
var player_bar: ProgressBar
var enemy_bar: ProgressBar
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
        ["jump", KEY_SPACE], ["crouch", KEY_S], ["punch", KEY_J],
        ["kick", KEY_K], ["block", KEY_L], ["special", KEY_U], ["restart", KEY_R]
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
    hp_label.add_theme_color_override("font_color", Color(0.66, 0.94, 0.82))
    root.add_child(hp_label)
    player_bar = _health_bar(root, Vector2(48, 86), Vector2(300, 10), Color(0.22, 0.88, 0.62))

    enemy_label = Label.new()
    enemy_label.position = Vector2(930, 62)
    enemy_label.add_theme_font_size_override("font_size", 17)
    enemy_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.55))
    root.add_child(enemy_label)
    enemy_bar = _health_bar(root, Vector2(930, 86), Vector2(278, 10), Color(0.95, 0.25, 0.28))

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

    # Console-style directional cross on the left side.
    _button(root, "▲", Vector2(104, 548), "jump", Color(0.16, 0.25, 0.39), true)
    _button(root, "▼", Vector2(104, 650), "crouch", Color(0.16, 0.25, 0.39), true)
    _button(root, "◀", Vector2(46, 606), "left", Color(0.16, 0.25, 0.39), true)
    _button(root, "▶", Vector2(162, 606), "right", Color(0.16, 0.25, 0.39), true)

    # Four circular emoji action buttons on the right.
    _button(root, "🦶", Vector2(948, 614), "kick", Color(0.55, 0.27, 0.13), true)
    _button(root, "👊", Vector2(1034, 548), "punch", Color(0.56, 0.17, 0.19), true)
    _button(root, "🛡️", Vector2(1118, 614), "block", Color(0.27, 0.23, 0.48), true)
    _button(root, "⚡", Vector2(1118, 520), "special", Color(0.58, 0.42, 0.12), true)

func _health_bar(root: Control, pos: Vector2, bar_size: Vector2, fill: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.position = pos
    bar.size = bar_size
    bar.min_value = 0
    bar.max_value = 100
    bar.value = 100
    bar.show_percentage = false
    var track := StyleBoxFlat.new()
    track.bg_color = Color(0.025, 0.035, 0.055, 0.95)
    track.border_color = Color(0.42, 0.5, 0.64, 0.65)
    track.set_border_width_all(1)
    track.set_corner_radius_all(5)
    var progress := StyleBoxFlat.new()
    progress.bg_color = fill
    progress.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("background", track)
    bar.add_theme_stylebox_override("fill", progress)
    root.add_child(bar)
    return bar

func _button(root: Control, caption: String, pos: Vector2, action: String, tint: Color, circular: bool = false) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = Vector2(58, 58) if circular and caption in ["▲", "▼", "◀", "▶"] else Vector2(72, 72)
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 27 if caption.length() <= 2 else 30)
    var normal := StyleBoxFlat.new()
    normal.bg_color = tint
    normal.border_color = tint.lightened(0.48)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(36 if circular else 14)
    normal.shadow_color = Color(0, 0, 0, 0.42)
    normal.shadow_size = 6
    normal.shadow_offset = Vector2(0, 3)
    b.add_theme_stylebox_override("normal", normal)
    var pressed = normal.duplicate()
    pressed.bg_color = tint.lightened(0.28)
    pressed.border_color = Color(1.0, 0.88, 0.62, 0.95)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_color_override("font_color", Color(1, 1, 1))
    b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
    b.button_down.connect(func(): Input.action_press(action))
    b.button_up.connect(func(): Input.action_release(action))
    root.add_child(b)
func _process(delta: float) -> void:
    clock += delta
    player_hit_flash = maxf(0.0, player_hit_flash - delta)
    enemy_hit_flash = maxf(0.0, enemy_hit_flash - delta)
    player_attack_anim = maxf(0.0, player_attack_anim - delta * 2.4)
    player_recoil = maxf(0.0, player_recoil - delta * 3.8)
    enemy_recoil = maxf(0.0, enemy_recoil - delta * 3.8)
    special_anim = maxf(0.0, special_anim - delta * 1.8)
    enemy_attack_anim = maxf(0.0, enemy_attack_anim - delta * 2.5)
    for i in range(heal_particles.size() - 1, -1, -1):
        heal_particles[i].life -= delta
        heal_particles[i].pos.y -= 35.0 * delta
        if heal_particles[i].life <= 0.0:
            heal_particles.remove_at(i)
    for i in range(health_drops.size() - 1, -1, -1):
        health_drops[i].life -= delta
        health_drops[i].bob += delta * 4.0
        if health_drops[i].life <= 0.0:
            health_drops.remove_at(i)
    for i in range(hit_particles.size() - 1, -1, -1):
        hit_particles[i].life -= delta
        hit_particles[i].pos += hit_particles[i].velocity * delta
        hit_particles[i].velocity.y += 420.0 * delta
        if hit_particles[i].life <= 0.0:
            hit_particles.remove_at(i)

    if game_over:
        if Input.is_action_just_pressed("restart"):
            _restart()
        queue_redraw()
        return

    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    kick_cooldown = maxf(0.0, kick_cooldown - delta)
    special_cooldown = maxf(0.0, special_cooldown - delta)
    enemy_cooldown = maxf(0.0, enemy_cooldown - delta)

    var direction := float(Input.is_action_pressed("right")) - float(Input.is_action_pressed("left"))
    player.x = clampf(player.x + direction * 360.0 * delta, 75.0, 1205.0)
    _collect_health_drops()

    jump_velocity += 1550.0 * delta
    player.y += jump_velocity * delta
    if player.y >= FLOOR_Y:
        player.y = FLOOR_Y
        jump_velocity = 0.0
    if Input.is_action_just_pressed("jump") and is_zero_approx(jump_velocity):
        jump_velocity = -650.0
    crouching = Input.is_action_pressed("crouch") and is_zero_approx(jump_velocity)

    blocking = Input.is_action_pressed("block")
    if Input.is_action_just_pressed("punch") and attack_cooldown <= 0.0:
        _attack(18.0, 112.0)
        attack_cooldown = 0.34
        player_attack_anim = 1.0
        player_attack_type = 1
    if Input.is_action_just_pressed("kick") and kick_cooldown <= 0.0:
        _attack(27.0, 145.0)
        kick_cooldown = 0.62
        player_attack_anim = 1.0
        player_attack_type = 2
    if Input.is_action_just_pressed("special") and special_cooldown <= 0.0:
        _attack(42.0, 205.0)
        special_cooldown = 4.0
        special_anim = 1.0
        player_attack_anim = 1.0
        player_attack_type = 3

    var dx := player.x - enemy.x
    if absf(dx) > 78.0:
        enemy.x += signf(dx) * (125.0 + minf(float(enemy_level) * 3.0, 100.0)) * delta
    elif enemy_cooldown <= 0.0:
        enemy_cooldown = maxf(0.52, 1.2 - float(enemy_level) * 0.012)
        enemy_attack_anim = 1.0
        enemy_attack_type = 1 if randf() < 0.5 else 2
        player_recoil = 0.8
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
        enemy_recoil = 0.75
        var impact := enemy + Vector2(0, -78)
        for spark in range(9):
            var angle := randf_range(-PI, PI)
            var speed := randf_range(90.0, 300.0)
            hit_particles.append({
                "pos": impact,
                "velocity": Vector2(cos(angle), sin(angle)) * speed,
                "life": randf_range(0.18, 0.42),
                "size": randf_range(2.0, 5.0)
            })
        if enemy_hp <= 0.0:
            defeated += 1
            enemy_level += 1
            enemy_hp = 70.0 + minf(float(enemy_level - 1) * 8.0, 180.0)
            var drop_position := enemy + Vector2(0, -8)
            health_drops.append({"pos": drop_position, "life": 18.0, "bob": 0.0, "amount": 20.0})
            enemy = Vector2(930.0 if defeated % 2 == 0 else 900.0, FLOOR_Y)
            status.text = "INIMIGO DERROTADO  •  COLETE O ORBE VERDE PARA RECUPERAR VIDA"
            get_tree().create_timer(1.0).timeout.connect(func():
                if not game_over:
                    status.text = ""
            )

func _collect_health_drops() -> void:
    for i in range(health_drops.size() - 1, -1, -1):
        var drop: Dictionary = health_drops[i]
        if player.distance_to(drop.pos) <= 48.0:
            var restored := float(drop.amount)
            var before := player_hp
            player_hp = minf(100.0, player_hp + restored)
            var gained := int(player_hp - before)
            health_drops.remove_at(i)
            if gained > 0:
                heal_particles.append({"pos": player + Vector2(0, -130), "life": 1.0})
                status.text = "ORBE COLETADO  •  +%d VIDA" % gained
            else:
                status.text = "VIDA JÁ ESTÁ CHEIA"
            break

func _refresh() -> void:
    hp_label.text = "VIDA  %03d / 100     •     DERROTADOS  %03d" % [int(player_hp), defeated]
    enemy_label.text = "OPONENTE %02d     •     %03d HP" % [enemy_level, int(maxf(0.0, enemy_hp))]
    wave_label.text = "ONDA  %02d" % (defeated + 1)
    if is_instance_valid(player_bar):
        player_bar.value = player_hp
    if is_instance_valid(enemy_bar):
        enemy_bar.max_value = 70.0 + minf(float(enemy_level - 1) * 8.0, 180.0)
        enemy_bar.value = enemy_hp

func _restart() -> void:
    player = Vector2(350, FLOOR_Y)
    enemy = Vector2(920, FLOOR_Y)
    player_hp = 100.0
    enemy_hp = 70.0
    enemy_level = 1
    defeated = 0
    enemy_cooldown = 0.0
    health_drops.clear()
    heal_particles.clear()
    hit_particles.clear()
    game_over = false
    status.text = ""
    _refresh()

func _draw() -> void:
    # The arena image is a Sprite2D in the scene, independent from this draw pass.
    # Atmospheric foreground effects are intentionally lightweight for mobile.
    _draw_atmosphere()
    _draw_shadow(player, 0.8)
    _draw_shadow(enemy, 0.8)
    _fighter(player, Color(0.22, 0.66, 1.0), true)
    if not game_over:
        _fighter(enemy, Color(0.96, 0.25, 0.22), false)
    for particle in hit_particles:
        var alpha := clampf(particle.life / 0.42, 0.0, 1.0)
        draw_line(particle.pos, particle.pos - particle.velocity.normalized() * 13.0, Color(1.0, 0.72, 0.38, alpha), particle.size, true)
        draw_circle(particle.pos, particle.size * 0.55, Color(1.0, 0.92, 0.72, alpha))
    for drop in health_drops:
        var drop_pos: Vector2 = drop.pos + Vector2(0, sin(drop.bob) * 5.0)
        var glow_alpha := 0.20 + 0.12 * sin(drop.bob * 1.7)
        draw_circle(drop_pos, 19.0, Color(0.18, 1.0, 0.56, glow_alpha))
        draw_circle(drop_pos, 10.0, Color(0.24, 0.96, 0.52, 0.95))
        draw_circle(drop_pos + Vector2(-3, -3), 3.0, Color(0.88, 1.0, 0.88, 0.95))
        draw_string(ThemeDB.fallback_font, drop_pos + Vector2(14, -13), "+20", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.55, 1.0, 0.7, 0.95))
    for particle in heal_particles:
        draw_circle(particle.pos, 5.0 * particle.life, Color(0.35, 1.0, 0.66, particle.life))
        draw_arc(particle.pos, 13.0 * particle.life, 0.0, TAU, 20, Color(0.48, 1.0, 0.75, particle.life), 2.0, true)
        draw_string(ThemeDB.fallback_font, particle.pos + Vector2(8, -8), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.5, 1.0, 0.7, particle.life))

func _draw_atmosphere() -> void:
    var pulse := 0.5 + 0.5 * sin(clock * 1.7)
    # Cool moonlight and a restrained warm arena glow.
    _draw_spotlight(Vector2(180, 84), Vector2(390, 548), Color(0.35, 0.58, 0.95, 0.035 + pulse * 0.018))
    _draw_spotlight(Vector2(1090, 84), Vector2(900, 548), Color(0.92, 0.28, 0.24, 0.025 + pulse * 0.015))
    draw_arc(Vector2(640, 565), 220.0 + pulse * 5.0, PI, TAU, 72, Color(0.46, 0.62, 0.88, 0.12), 2.0, true)
    for i in range(18):
        var x := fposmod(float(i) * 173.0 + clock * (8.0 + float(i % 3) * 3.0), WORLD_W)
        var y := 250.0 + fposmod(float(i) * 71.0 + sin(clock + float(i)) * 16.0, 285.0)
        var alpha := 0.12 + 0.12 * (0.5 + 0.5 * sin(clock * 2.0 + float(i)))
        draw_circle(Vector2(x, y), 1.2, Color(0.7, 0.82, 1.0, alpha))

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
    draw_colored_polygon(PackedVector2Array([origin, target + side, target - side]), tint)

func _draw_shadow(pos: Vector2, alpha: float) -> void:
    draw_set_transform(pos + Vector2(0, 5), 0.0, Vector2(1.0, 0.22))
    draw_circle(Vector2.ZERO, 43, Color(0.0, 0.0, 0.0, 0.48 * alpha))
    draw_set_transform(Vector2.ZERO)

func _fighter(pos: Vector2, tint: Color, is_player: bool) -> void:
    # Classic stick figure: animation comes from articulated joints, not armor or clothing.
    var moving := absf(Input.get_axis("left", "right")) > 0.1 if is_player else absf(enemy.x - player.x) > 85.0
    var phase := clock * (10.5 if moving else 2.6) + (0.0 if is_player else 1.7)
    var bob := sin(phase * 2.0) * (3.0 if moving else 1.2)
    var facing := 1.0 if (enemy.x >= player.x if is_player else player.x >= enemy.x) else -1.0
    var attack := player_attack_anim if is_player else enemy_attack_anim
    var attack_type := player_attack_type if is_player else enemy_attack_type
    var recoil := player_recoil if is_player else enemy_recoil
    var flash := player_hit_flash if is_player else enemy_hit_flash
    var color := Color(1.0, 1.0, 1.0) if flash > 0.0 else tint
    var crouch := 19.0 if (is_player and crouching) else 0.0
    var airborne := maxf(0.0, FLOOR_Y - pos.y)
    var run := sin(phase)
    var stride := run * (18.0 if moving else 2.0)
    var attack_phase := 1.0 - attack
    var punch_extend := 0.0
    var kick_extend := 0.0
    if attack > 0.0:
        if attack_type == 2:
            kick_extend = sin(attack_phase * PI) * 42.0
        else:
            punch_extend = sin(attack_phase * PI) * (52.0 if attack_type == 3 else 36.0)

    var p := pos + Vector2(0, bob + crouch)
    var head := p + Vector2(-recoil * 7.0 * facing, -111.0 + airborne * 0.12)
    var neck := p + Vector2(-recoil * 4.0 * facing, -88.0)
    var shoulder := p + Vector2(-recoil * 9.0 * facing, -78.0)
    var hip := p + Vector2(recoil * 8.0 * facing, -39.0)
    var ink := Color(0.025, 0.035, 0.055, 1.0)
    var line_color := color
    var thick := 7.0

    # Shadow and simple round head preserve the recognizable stickman silhouette.
    draw_circle(head + Vector2(2, 3), 15.0, ink)
    draw_circle(head, 13.0, line_color)
    draw_arc(head + Vector2(-1, -1), 13.0, PI * 1.05, PI * 1.9, 18, line_color.lightened(0.32), 2.0, true)
    draw_circle(head + Vector2(5.0 * facing, -1), 1.8, ink)
    draw_line(neck, shoulder, ink, thick + 2.0, true)
    draw_line(shoulder, hip, ink, thick + 3.0, true)
    draw_line(neck, shoulder, line_color, thick - 2.0, true)
    draw_line(shoulder, hip, line_color, thick - 1.0, true)

    # Rear arm swings opposite the front leg while running.
    var rear_shoulder := shoulder + Vector2(-7.0 * facing, 3)
    var rear_elbow := rear_shoulder + Vector2((-17.0 - stride * 0.48) * facing, 15.0 + run * 5.0)
    var rear_hand := rear_elbow + Vector2((-12.0 + stride * 0.3) * facing, 14.0 - run * 4.0)
    if attack > 0.0:
        rear_elbow += Vector2(-8.0 * facing, 5.0)
    draw_line(rear_shoulder, rear_elbow, ink, thick + 2.0, true)
    draw_line(rear_elbow, rear_hand, ink, thick + 2.0, true)
    draw_line(rear_shoulder, rear_elbow, line_color.darkened(0.12), thick - 2.0, true)
    draw_line(rear_elbow, rear_hand, line_color, thick - 2.0, true)
    draw_circle(rear_hand, 4.5, line_color)

    # Front arm has a clear wind-up, extension and follow-through.
    var front_shoulder := shoulder + Vector2(7.0 * facing, 1)
    var front_elbow := front_shoulder + Vector2((16.0 + punch_extend * 0.35) * facing, 17.0 - punch_extend * 0.18)
    var front_hand := front_elbow + Vector2((12.0 + punch_extend) * facing, 8.0 - punch_extend * 0.25)
    if is_player and blocking:
        front_elbow = front_shoulder + Vector2(12.0 * facing, -20.0)
        front_hand = front_elbow + Vector2(5.0 * facing, -18.0)
    draw_line(front_shoulder, front_elbow, ink, thick + 3.0, true)
    draw_line(front_elbow, front_hand, ink, thick + 3.0, true)
    draw_line(front_shoulder, front_elbow, line_color, thick - 1.0, true)
    draw_line(front_elbow, front_hand, line_color, thick - 1.0, true)
    draw_circle(front_hand, 5.0, line_color)
    if punch_extend > 8.0:
        var trail_start := front_hand - Vector2(20.0 * facing, -2.0)
        draw_line(trail_start, front_hand + Vector2(9.0 * facing, 0), Color(1.0, 0.85, 0.48, attack * 0.7), 2.5, true)

    # Legs articulate independently; kicks extend the lead leg with a bent support leg.
    var left_hip := hip + Vector2(-4.0, 0)
    var right_hip := hip + Vector2(4.0, 0)
    var left_knee: Vector2
    var right_knee: Vector2
    var left_foot: Vector2
    var right_foot: Vector2
    if kick_extend > 1.0:
        left_knee = left_hip + Vector2(-8.0 * facing, 20.0)
        left_foot = left_knee + Vector2(-5.0 * facing, 19.0)
        right_knee = right_hip + Vector2((10.0 - kick_extend * 0.12) * facing, 22.0)
        right_foot = right_knee + Vector2((14.0 + kick_extend) * facing, 3.0 - kick_extend * 0.18)
    else:
        left_knee = left_hip + Vector2((-11.0 + stride) * facing, 22.0)
        right_knee = right_hip + Vector2((11.0 - stride) * facing, 22.0)
        left_foot = left_knee + Vector2((-7.0 + stride * 0.42) * facing, 21.0)
        right_foot = right_knee + Vector2((8.0 - stride * 0.42) * facing, 21.0)
    for segment in [[left_hip, left_knee], [left_knee, left_foot], [right_hip, right_knee], [right_knee, right_foot]]:
        draw_line(segment[0], segment[1], ink, thick + 3.0, true)
    for segment in [[left_hip, left_knee], [left_knee, left_foot], [right_hip, right_knee], [right_knee, right_foot]]:
        draw_line(segment[0], segment[1], line_color, thick - 1.0, true)
    draw_line(left_foot, left_foot + Vector2(10.0 * facing, 0), ink, 4.0, true)
    draw_line(right_foot, right_foot + Vector2(10.0 * facing, 0), ink, 4.0, true)
    draw_circle(hip, 4.5, line_color)

    if is_player and special_anim > 0.0:
        draw_arc(p + Vector2(0, -63), 42.0 + (1.0 - special_anim) * 72.0, 0.0, TAU, 40, Color(1.0, 0.78, 0.3, special_anim * 0.8), 3.0, true)
    if recoil > 0.1:
        draw_arc(shoulder + Vector2(-18.0 * facing, 0), 17.0 * recoil, -1.2, 1.2, 16, Color(1.0, 0.92, 0.8, recoil), 2.0, true)
