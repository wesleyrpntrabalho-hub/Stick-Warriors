extends Node2D

class PieceVisual extends Control:
    var piece := "."
    func set_piece(value: String) -> void:
        piece = value
        queue_redraw()
    func _draw() -> void:
        if piece == ".":
            return
        var white := (piece == "w" or piece == "W") if piece.to_lower() in ["w", "b"] else piece == piece.to_upper()
        var fill := Color("#f7f1df") if white else Color("#202a25")
        var rim := Color("#293a30") if white else Color("#d9d0bd")
        var accent := Color("#c99d4b")
        var w := size.x
        var h := size.y
        var cx := w * 0.5
        if piece.to_lower() in ["w", "b"]:
            var radius := minf(w, h) * 0.34
            draw_circle(Vector2(cx, h*.53+2), radius+2, Color(0,0,0,.28))
            draw_circle(Vector2(cx, h*.53), radius, rim)
            draw_circle(Vector2(cx, h*.53-1), radius-4, fill)
            draw_arc(Vector2(cx,h*.53-1),radius-7,0,TAU,48,accent,2.2)
            if piece in ["W","B"]:
                draw_circle(Vector2(cx,h*.53),radius*.45,accent)
            return
        var base := h*.79
        draw_circle(Vector2(cx,base),w*.29,rim)
        draw_circle(Vector2(cx,base-2),w*.25,fill)
        var kind := piece.to_upper()
        if kind == "P":
            draw_rect(Rect2(cx-w*.07,h*.48,w*.14,h*.23),rim)
            draw_circle(Vector2(cx,h*.36),w*.12,rim)
            draw_rect(Rect2(cx-w*.045,h*.49,w*.09,h*.20),fill)
            draw_circle(Vector2(cx,h*.35),w*.09,fill)
        elif kind == "R":
            draw_rect(Rect2(cx-w*.22,h*.38,w*.44,h*.34),rim)
            draw_rect(Rect2(cx-w*.17,h*.41,w*.34,h*.29),fill)
            for j in range(3):
                draw_rect(Rect2(cx-w*.22+j*w*.15,h*.29,w*.11,h*.16),rim)
                draw_rect(Rect2(cx-w*.19+j*w*.15,h*.32,w*.08,h*.13),fill)
        elif kind == "N":
            draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.22,h*.70),Vector2(cx-w*.16,h*.48),Vector2(cx-w*.02,h*.37),Vector2(cx-w*.07,h*.22),Vector2(cx+w*.10,h*.29),Vector2(cx+w*.22,h*.48),Vector2(cx+w*.16,h*.70)]),rim)
            draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.16,h*.66),Vector2(cx-w*.11,h*.50),Vector2(cx+w*.01,h*.41),Vector2(cx-w*.01,h*.31),Vector2(cx+w*.08,h*.36),Vector2(cx+w*.16,h*.51),Vector2(cx+w*.11,h*.66)]),fill)
            draw_circle(Vector2(cx+w*.055,h*.40),2.3,accent)
        elif kind == "B":
            draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.12,h*.69),Vector2(cx-w*.18,h*.45),Vector2(cx,h*.30),Vector2(cx+w*.18,h*.45),Vector2(cx+w*.12,h*.69)]),rim)
            draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.09,h*.65),Vector2(cx-w*.13,h*.47),Vector2(cx,h*.36),Vector2(cx+w*.13,h*.47),Vector2(cx+w*.09,h*.65)]),fill)
            draw_circle(Vector2(cx,h*.27),w*.08,rim)
            draw_line(Vector2(cx-w*.03,h*.25),Vector2(cx+w*.04,h*.34),accent,2.5)
        elif kind == "Q":
            draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.23,h*.69),Vector2(cx-w*.17,h*.43),Vector2(cx-w*.08,h*.55),Vector2(cx,h*.35),Vector2(cx+w*.08,h*.55),Vector2(cx+w*.17,h*.43),Vector2(cx+w*.23,h*.69)]),rim)
            draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.17,h*.65),Vector2(cx-w*.12,h*.48),Vector2(cx-w*.06,h*.59),Vector2(cx,h*.43),Vector2(cx+w*.06,h*.59),Vector2(cx+w*.12,h*.48),Vector2(cx+w*.17,h*.65)]),fill)
            draw_circle(Vector2(cx-w*.17,h*.42),w*.035,accent)
            draw_circle(Vector2(cx,h*.34),w*.035,accent)
            draw_circle(Vector2(cx+w*.17,h*.42),w*.035,accent)
        else:
            draw_rect(Rect2(cx-w*.07,h*.34,w*.14,h*.35),rim)
            draw_rect(Rect2(cx-w*.04,h*.37,w*.08,h*.29),fill)
            draw_circle(Vector2(cx,h*.29),w*.11,rim)
            draw_circle(Vector2(cx,h*.29),w*.075,fill)
            draw_rect(Rect2(cx-w*.025,h*.12,w*.05,h*.20),accent)
            draw_rect(Rect2(cx-w*.11,h*.17,w*.22,h*.045),accent)

const LIGHT := Color("#e8dfc9")
const DARK := Color("#526b58")
const SELECTED := Color("#e2a93b")
const HINT := Color("#77c9a0")
const WHITE_PIECES := {"K":"♔","Q":"♕","R":"♖","B":"♗","N":"♘","P":"♙"}
const BLACK_PIECES := {"k":"♚","q":"♛","r":"♜","b":"♝","n":"♞","p":"♟"}
const VALUES := {"P":100,"N":320,"B":330,"R":500,"Q":900,"K":20000}
const CHECKER_VALUE := 100
var mode := ""
var board := []
var turn := "w"
var selected := -1
var legal_moves := []
var history := []
var hints_enabled := false
var hint_move = null
var game_finished := false
var thinking := false
var status_label: Label
var board_grid: GridContainer
var square_buttons := []
var piece_visuals := []
var hint_toggle: CheckButton
var hint_button: Button
var undo_button: Button
var restart_button: Button
var home_button: Button
var hint_label: Label
var turn_label: Label
var title_label: Label
var castling := "KQkq"
var en_passant := -1
var last_move := {}
var ai_depth := 2

func _ready() -> void:
    _show_home()

func _style_panel(panel: PanelContainer, color: Color) -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(18)
    style.set_border_width_all(1)
    style.border_color = Color("#465b4d")
    panel.add_theme_stylebox_override("panel", style)

func _clear_ui() -> void:
    piece_visuals.clear()
    square_buttons.clear()
    for child in get_children():
        child.queue_free()

func _show_home() -> void:
    _clear_ui()
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)
    var bg := ColorRect.new()
    bg.color = Color("#17251f")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(bg)
    var glow := ColorRect.new()
    glow.color = Color(0.28, 0.42, 0.31, 0.12)
    glow.position = Vector2(0, 0)
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(glow)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(center)
    var column := VBoxContainer.new()
    column.custom_minimum_size = Vector2(minf(560.0, get_viewport_rect().size.x - 48.0), 0)
    column.add_theme_constant_override("separation", 20)
    center.add_child(column)
    var title := Label.new()
    title.text = "TABULEIRO"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 54)
    title.add_theme_color_override("font_color", Color("#f1e7ce"))
    column.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "Dois jogos clássicos. Uma inteligência para desafiar você."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 18)
    subtitle.add_theme_color_override("font_color", Color("#b5c7b5"))
    column.add_child(subtitle)
    var spacer := Control.new()
    spacer.custom_minimum_size.y = 14
    column.add_child(spacer)
    var chess := _menu_button("♔   XADREZ", "Estratégia, desenvolvimento e xeque-mate")
    column.add_child(chess)
    chess.pressed.connect(func(): _start_game("chess"))
    var checkers := _menu_button("●   DAMAS", "Capturas obrigatórias e coroação")
    column.add_child(checkers)
    checkers.pressed.connect(func(): _start_game("checkers"))
    var footer := Label.new()
    footer.text = "JOGUE NO SEU RITMO  •  DICAS OPCIONAIS"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 14)
    footer.add_theme_color_override("font_color", Color("#8da28e"))
    column.add_child(footer)

func _menu_button(caption: String, detail: String) -> Button:
    var button := Button.new()
    button.custom_minimum_size = Vector2(minf(520.0, get_viewport_rect().size.x - 88.0), 104)
    button.text = caption + "\n" + detail
    button.add_theme_font_size_override("font_size", 25)
    button.add_theme_color_override("font_color", Color("#f5f0df"))
    button.add_theme_color_override("font_hover_color", Color("#ffffff"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#304637")
    normal.border_color = Color("#789477")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(16)
    normal.content_margin_left = 24
    normal.content_margin_right = 24
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color("#3e5b46")
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    return button

func _start_game(which: String) -> void:
    mode = which
    board = _new_chess_board() if mode == "chess" else _new_checkers_board()
    turn = "w"
    selected = -1
    history.clear()
    castling = "KQkq"
    en_passant = -1
    last_move = {}
    game_finished = false
    thinking = false
    hint_move = null
    ai_depth = 2 if mode == "chess" else 4
    _build_game_ui()
    _refresh_board()

func _new_chess_board() -> Array:
    return ["r","n","b","q","k","b","n","r",
        "p","p","p","p","p","p","p","p",
        ".",".",".",".",".",".",".",".",
        ".",".",".",".",".",".",".",".",
        ".",".",".",".",".",".",".",".",
        ".",".",".",".",".",".",".",".",
        "P","P","P","P","P","P","P","P",
        "R","N","B","Q","K","B","N","R"]

func _new_checkers_board() -> Array:
    var b := []
    for r in range(8):
        for c in range(8):
            if (r + c) % 2 == 1 and r < 3:
                b.append("b")
            elif (r + c) % 2 == 1 and r > 4:
                b.append("w")
            else:
                b.append(".")
    return b

func _build_game_ui() -> void:
    _clear_ui()
    piece_visuals.clear()
    square_buttons.clear()
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)
    var bg := ColorRect.new()
    bg.color = Color("#17251f")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(bg)

    var main := VBoxContainer.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    main.add_theme_constant_override("separation", 8)
    main.offset_left = 22
    main.offset_top = 14
    main.offset_right = -22
    main.offset_bottom = -14
    root.add_child(main)

    var top := HBoxContainer.new()
    top.custom_minimum_size.y = 48
    main.add_child(top)
    home_button = Button.new()
    home_button.text = "‹  MENU"
    home_button.custom_minimum_size = Vector2(108, 42)
    top.add_child(home_button)
    home_button.pressed.connect(_show_home)
    title_label = Label.new()
    title_label.text = "XADREZ" if mode == "chess" else "DAMAS"
    title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 27)
    title_label.add_theme_color_override("font_color", Color("#f1e7ce"))
    top.add_child(title_label)
    turn_label = Label.new()
    turn_label.text = "SUA VEZ"
    turn_label.custom_minimum_size = Vector2(108, 42)
    turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    turn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    turn_label.add_theme_color_override("font_color", Color("#d5c99f"))
    top.add_child(turn_label)

    var center := CenterContainer.new()
    center.size_flags_vertical = Control.SIZE_EXPAND_FILL
    main.add_child(center)
    var board_panel := PanelContainer.new()
    _style_panel(board_panel, Color("#293b30"))
    board_panel.add_theme_stylebox_override("panel", _panel_style(Color("#293b30"), 12))
    board_panel.add_theme_constant_override("margin_left", 10)
    board_panel.add_theme_constant_override("margin_right", 10)
    board_panel.add_theme_constant_override("margin_top", 10)
    board_panel.add_theme_constant_override("margin_bottom", 10)
    center.add_child(board_panel)
    board_grid = GridContainer.new()
    board_grid.columns = 8
    board_grid.add_theme_constant_override("h_separation", 1)
    board_grid.add_theme_constant_override("v_separation", 1)
    board_panel.add_child(board_grid)
    square_buttons.clear()
    for i in range(64):
        var button := Button.new()
        var cell_size := floorf(minf(78.0, (get_viewport_rect().size.x - 100.0) / 8.0))
        button.custom_minimum_size = Vector2(cell_size, cell_size)
        button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        button.focus_mode = Control.FOCUS_NONE
        button.add_theme_font_size_override("font_size", 42 if mode == "chess" else 38)
        button.text = ""
        button.pressed.connect(_on_square.bind(i))
        board_grid.add_child(button)
        square_buttons.append(button)
        var visual := PieceVisual.new()
        visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.add_child(visual)
        piece_visuals.append(visual)

    var controls := GridContainer.new()
    controls.columns = 2
    controls.add_theme_constant_override("h_separation", 8)
    controls.add_theme_constant_override("v_separation", 8)
    controls.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    main.add_child(controls)
    undo_button = _control_button("↶  DESFAZER")
    controls.add_child(undo_button)
    undo_button.pressed.connect(_undo)
    restart_button = _control_button("REINICIAR")
    controls.add_child(restart_button)
    restart_button.pressed.connect(func(): _start_game(mode))
    hint_toggle = CheckButton.new()
    hint_toggle.text = "Modo dicas"
    hint_toggle.button_pressed = false
    hint_toggle.add_theme_color_override("font_color", Color("#e8e0c9"))
    controls.add_child(hint_toggle)
    hint_toggle.toggled.connect(_on_hint_toggle)
    hint_button = _control_button("✦  PEDIR DICA")
    controls.add_child(hint_button)
    hint_button.disabled = true
    hint_button.pressed.connect(_request_hint)

    hint_label = Label.new()
    hint_label.text = "Dicas desativadas. Ative o modo quando quiser uma orientação."
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.custom_minimum_size.y = 34
    hint_label.add_theme_color_override("font_color", Color("#b9c9b4"))
    hint_label.add_theme_font_size_override("font_size", 15)
    main.add_child(hint_label)
    status_label = Label.new()
    status_label.text = "Você joga com as peças claras."
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_color_override("font_color", Color("#f1e7ce"))
    status_label.add_theme_font_size_override("font_size", 17)
    main.add_child(status_label)

func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(radius)
    s.set_border_width_all(1)
    s.border_color = Color("#6e866d")
    return s

func _control_button(text_value: String) -> Button:
    var b := Button.new()
    b.text = text_value
    b.custom_minimum_size = Vector2(154, 46)
    b.add_theme_font_size_override("font_size", 15)
    var s := _panel_style(Color("#354b3b"), 10)
    b.add_theme_stylebox_override("normal", s)
    var h := s.duplicate()
    h.bg_color = Color("#4c674f")
    b.add_theme_stylebox_override("hover", h)
    b.add_theme_stylebox_override("pressed", h)
    b.add_theme_color_override("font_color", Color("#f4ecd8"))
    return b

func _on_hint_toggle(value: bool) -> void:
    hints_enabled = value
    hint_button.disabled = not value or thinking or game_finished
    hint_move = null
    hint_label.text = "Modo dicas ativado. Toque em PEDIR DICA quando quiser." if value else "Dicas desativadas. Você joga sem sugestões."
    _refresh_board()

func _on_square(index: int) -> void:
    if game_finished or thinking or turn != "w":
        return
    var moves := _legal_moves()
    if selected >= 0:
        var chosen := []
        for m in moves:
            if int(m.from) == selected and int(m.to) == index:
                chosen.append(m)
        if not chosen.is_empty():
            _play_move(chosen[0])
            return
    if _is_player_piece(board[index]):
        selected = index
        hint_move = null
    else:
        selected = -1
    _refresh_board()

func _is_player_piece(piece: String) -> bool:
    if piece == ".":
        return false
    return piece == piece.to_upper() if mode == "chess" else piece == "w"

func _refresh_board() -> void:
    if not is_instance_valid(board_grid):
        return
    legal_moves = _legal_moves() if turn == "w" and not game_finished else []
    for i in range(64):
        var button: Button = square_buttons[i]
        var r := i / 8
        var c := i % 8
        var base := LIGHT if (r + c) % 2 == 0 else DARK
        if selected == i:
            base = SELECTED
        elif hint_move != null and (i == int(hint_move.from) or i == int(hint_move.to)):
            base = HINT
        var style := StyleBoxFlat.new()
        style.bg_color = base
        style.set_corner_radius_all(0)
        button.add_theme_stylebox_override("normal", style)
        button.add_theme_stylebox_override("hover", style)
        button.add_theme_stylebox_override("pressed", style)
        button.add_theme_stylebox_override("focus", style)
        var piece: String = board[i]
        piece_visuals[i].set_piece(piece)
    if is_instance_valid(turn_label):
        turn_label.text = "SUA VEZ" if turn == "w" and not game_finished else ("IA PENSANDO…" if thinking else "FIM DE JOGO")
    if is_instance_valid(hint_button):
        hint_button.disabled = not hints_enabled or thinking or game_finished or turn != "w"

func _request_hint() -> void:
    if not hints_enabled or thinking or game_finished or turn != "w":
        return
    var best := _find_best_move(board, turn, castling, en_passant, 2 if mode == "chess" else 3)
    if best.is_empty():
        hint_label.text = "Não encontrei uma jogada disponível."
        return
    hint_move = best
    var from_text := _square_name(int(best.from))
    var to_text := _square_name(int(best.to))
    var explanation := _explain_move(best)
    hint_label.text = "Sugestão: %s → %s. %s" % [from_text, to_text, explanation]
    _refresh_board()

func _explain_move(m: Dictionary) -> String:
    if mode == "checkers":
        return "Capturar uma peça ou avançar para ganhar espaço." if m.has("captures") and not m.captures.is_empty() else "Avance mantendo suas peças protegidas."
    var p: String = board[int(m.from)].to_upper()
    if m.has("capture") and m.capture:
        return "Captura uma peça adversária."
    if p == "P":
        return "Ajuda a controlar o centro e abrir linhas."
    if p == "N" or p == "B":
        return "Desenvolve uma peça e melhora sua atividade."
    if p == "K":
        return "Melhora a segurança do rei."
    return "Melhora sua posição e cria novas possibilidades."

func _play_move(move: Dictionary) -> void:
    history.append(_snapshot())
    _apply_move(move)
    selected = -1
    hint_move = null
    _check_end()
    _refresh_board()
    if not game_finished:
        thinking = true
        _refresh_board()
        call_deferred("_ai_turn")

func _ai_turn() -> void:
    await get_tree().create_timer(0.28).timeout
    if game_finished:
        thinking = false
        return
    var best := _find_best_move(board, turn, castling, en_passant, ai_depth)
    thinking = false
    if best.is_empty():
        _check_end()
        _refresh_board()
        return
    _apply_move(best)
    _check_end()
    _refresh_board()

func _undo() -> void:
    if history.is_empty() or thinking:
        return
    var snap: Dictionary = history.pop_back()
    _restore(snap)
    if turn == "b" and not history.is_empty():
        snap = history.pop_back()
        _restore(snap)
    game_finished = false
    hint_move = null
    status_label.text = "Jogada desfeita."
    _refresh_board()

func _snapshot() -> Dictionary:
    return {"board": board.duplicate(), "turn": turn, "castling": castling, "ep": en_passant, "last": last_move.duplicate(), "finished": game_finished}

func _restore(s: Dictionary) -> void:
    board = s.board.duplicate()
    turn = s.turn
    castling = s.castling
    en_passant = s.ep
    last_move = s.last.duplicate()
    game_finished = s.finished

func _apply_move(m: Dictionary) -> void:
    if mode == "chess":
        _apply_chess(m)
    else:
        _apply_checkers(m)
    turn = "b" if turn == "w" else "w"

func _apply_chess(m: Dictionary) -> void:
    var f := int(m.from)
    var t := int(m.to)
    var piece: String = board[f]
    var captured: String = board[t]
    board[f] = "."
    if m.get("ep", false):
        board[t + (8 if turn == "w" else -8)] = "."
    board[t] = m.get("promotion", piece)
    if m.get("castle", "") == "K":
        board[t - 1] = board[t + 1]
        board[t + 1] = "."
    elif m.get("castle", "") == "Q":
        board[t + 1] = board[t - 2]
        board[t - 2] = "."
    if piece == "K":
        castling = castling.replace("K", "").replace("Q", "")
    if piece == "k":
        castling = castling.replace("k", "").replace("q", "")
    if f == 63 or t == 63: castling = castling.replace("K", "")
    if f == 56 or t == 56: castling = castling.replace("Q", "")
    if f == 7 or t == 7: castling = castling.replace("k", "")
    if f == 0 or t == 0: castling = castling.replace("q", "")
    en_passant = (f + t) / 2 if piece.to_lower() == "p" and abs(t - f) == 16 else -1
    last_move = {"from": f, "to": t, "capture": captured != "." or m.get("ep", false)}

func _apply_checkers(m: Dictionary) -> void:
    var f := int(m.from)
    var t := int(m.to)
    var piece: String = board[f]
    board[f] = "."
    for cap in m.get("captures", []):
        board[int(cap)] = "."
    if piece == "w" and t / 8 == 0: piece = "W"
    if piece == "b" and t / 8 == 7: piece = "B"
    board[t] = piece
    last_move = {"from": f, "to": t, "capture": not m.get("captures", []).is_empty()}

func _check_end() -> void:
    var moves := _legal_moves()
    if moves.is_empty():
        game_finished = true
        var winner := "Você venceu!" if turn == "b" else "A IA venceu."
        if mode == "chess" and not _in_check(board, turn):
            status_label.text = "EMPATE POR AFOGAMENTO."
        elif mode == "chess":
            status_label.text = "XEQUE-MATE!  " + winner
        else:
            status_label.text = "Sem jogadas legais.  " + winner
    else:
        status_label.text = "Sua vez." if turn == "w" else "Vez da IA."

func _legal_moves() -> Array:
    return _legal_chess(board, turn, castling, en_passant) if mode == "chess" else _legal_checkers(board, turn)

func _legal_chess(b: Array, color: String, rights: String, ep: int) -> Array:
    var candidates := _pseudo_chess(b, color, rights, ep)
    var result := []
    for m in candidates:
        var copy := b.duplicate()
        _apply_chess_to(copy, m, color)
        if not _in_check(copy, color):
            result.append(m)
    return result

func _pseudo_chess(b: Array, color: String, rights: String, ep: int) -> Array:
    var out := []
    for i in range(64):
        var p: String = b[i]
        if p == "." or _piece_color(p) != color:
            continue
        var kind := p.to_upper()
        var r := i / 8
        var c := i % 8
        if kind == "P":
            var dir := -1 if color == "w" else 1
            var nr := r + dir
            if _inside(nr, c) and b[nr * 8 + c] == ".":
                _add_pawn_move(out, i, nr * 8 + c, color)
                var start_row := 6 if color == "w" else 1
                if r == start_row and b[(r + dir * 2) * 8 + c] == ".":
                    out.append({"from": i, "to": (r + dir * 2) * 8 + c})
            for dc in [-1, 1]:
                var nc: int = c + dc
                if _inside(nr, nc):
                    var target: int = nr * 8 + nc
                    if b[target] != "." and _piece_color(b[target]) != color:
                        _add_pawn_move(out, i, target, color)
                    elif target == ep:
                        out.append({"from": i, "to": target, "ep": true})
        elif kind == "N":
            for d in [Vector2i(-2,-1),Vector2i(-2,1),Vector2i(-1,-2),Vector2i(-1,2),Vector2i(1,-2),Vector2i(1,2),Vector2i(2,-1),Vector2i(2,1)]:
                _try_chess_target(out, b, i, r + d.x, c + d.y, color)
        elif kind in ["B", "R", "Q", "K"]:
            var dirs := []
            if kind in ["B","Q","K"]:
                dirs.append_array([Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)])
            if kind in ["R","Q","K"]:
                dirs.append_array([Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)])
            for d in dirs:
                var nr: int = r + d.x
                var nc: int = c + d.y
                while _inside(nr, nc):
                    var target: int = nr * 8 + nc
                    if b[target] == ".":
                        out.append({"from": i, "to": target})
                    elif _piece_color(b[target]) != color:
                        out.append({"from": i, "to": target})
                        break
                    else:
                        break
                    if kind == "K": break
                    nr += d.x
                    nc += d.y
            if kind == "K" and not _in_check(b, color):
                var row := 7 if color == "w" else 0
                if r == row and c == 4:
                    var enemy := "b" if color == "w" else "w"
                    var king_right := "K" if color == "w" else "k"
                    var queen_right := "Q" if color == "w" else "q"
                    if rights.contains(king_right) and b[row*8+5] == "." and b[row*8+6] == "." and b[row*8+7].to_lower() == "r" and not _square_attacked(b,row*8+5,enemy) and not _square_attacked(b,row*8+6,enemy):
                        out.append({"from":i,"to":row*8+6,"castle":"K"})
                    if rights.contains(queen_right) and b[row*8+1] == "." and b[row*8+2] == "." and b[row*8+3] == "." and b[row*8].to_lower() == "r" and not _square_attacked(b,row*8+3,enemy) and not _square_attacked(b,row*8+2,enemy):
                        out.append({"from":i,"to":row*8+2,"castle":"Q"})
    return out

func _add_pawn_move(out: Array, f: int, t: int, color: String) -> void:
    if t / 8 == 0 or t / 8 == 7:
        out.append({"from":f,"to":t,"promotion":"Q" if color == "w" else "q"})
    else:
        out.append({"from":f,"to":t})

func _try_chess_target(out: Array, b: Array, f: int, r: int, c: int, color: String) -> void:
    if not _inside(r,c): return
    var t := r*8+c
    if b[t] == "." or _piece_color(b[t]) != color:
        out.append({"from":f,"to":t})

func _apply_chess_to(b: Array, m: Dictionary, color: String) -> void:
    var f := int(m.from)
    var t := int(m.to)
    var p: String = b[f]
    b[f] = "."
    if m.get("ep", false): b[t + (8 if color == "w" else -8)] = "."
    b[t] = m.get("promotion", p)
    if m.get("castle", "") == "K":
        b[t-1] = b[t+1]; b[t+1] = "."
    elif m.get("castle", "") == "Q":
        b[t+1] = b[t-2]; b[t-2] = "."

func _in_check(b: Array, color: String) -> bool:
    var king := "K" if color == "w" else "k"
    var idx := b.find(king)
    if idx < 0: return true
    return _square_attacked(b, idx, "b" if color == "w" else "w")

func _square_attacked(b: Array, target: int, by: String) -> bool:
    var tr := target / 8
    var tc := target % 8
    for i in range(64):
        var p: String = b[i]
        if p == "." or _piece_color(p) != by: continue
        var kind := p.to_upper()
        var r := i / 8
        var c := i % 8
        var dr := tr-r
        var dc := tc-c
        if kind == "P":
            if dr == (-1 if by == "w" else 1) and abs(dc) == 1: return true
        elif kind == "N":
            if abs(dr)*abs(dc) == 2: return true
        elif kind == "K":
            if max(abs(dr),abs(dc)) == 1: return true
        elif kind in ["B","R","Q"]:
            var diagonal: bool = abs(dr) == abs(dc) and dr != 0
            var straight := (dr == 0) != (dc == 0)
            if (kind == "B" and not diagonal) or (kind == "R" and not straight) or (kind == "Q" and not (diagonal or straight)): continue
            var sr := signi(dr)
            var sc := signi(dc)
            var rr := r+sr
            var cc := c+sc
            var blocked := false
            while rr != tr or cc != tc:
                if b[rr*8+cc] != ".": blocked = true; break
                rr += sr; cc += sc
            if not blocked: return true
    return false

func _legal_checkers(b: Array, color: String) -> Array:
    var captures := []
    var quiet := []
    for i in range(64):
        var p: String = b[i]
        if p == "." or _checker_color(p) != color: continue
        var r := i/8
        var c := i%8
        if p.to_lower() == "w" or p.to_lower() == "b":
            var dirs := [-1] if color == "w" else [1]
            for dr in dirs:
                for dc in [-1,1]:
                    var nr: int = r+dr
                    var nc: int = c+dc
                    if _inside(nr,nc) and b[nr*8+nc] == ".":
                        quiet.append({"from":i,"to":nr*8+nc,"captures":[]})
                    var jr: int = r+dr*2
                    var jc: int = c+dc*2
                    if _inside(jr,jc) and b[nr*8+nc] != "." and _checker_color(b[nr*8+nc]) != color and b[jr*8+jc] == ".":
                        captures.append({"from":i,"to":jr*8+jc,"captures":[nr*8+nc]})
        else:
            for dr in [-1,1]:
                for dc in [-1,1]:
                    var nr: int = r+dr
                    var nc: int = c+dc
                    while _inside(nr,nc) and b[nr*8+nc] == ".":
                        quiet.append({"from":i,"to":nr*8+nc,"captures":[]})
                        nr += dr; nc += dc
                    if _inside(nr,nc) and _checker_color(b[nr*8+nc]) != color and b[nr*8+nc] != ".":
                        var jr: int = nr+dr
                        var jc: int = nc+dc
                        while _inside(jr,jc) and b[jr*8+jc] == ".":
                            captures.append({"from":i,"to":jr*8+jc,"captures":[nr*8+nc]})
                            jr += dr; jc += dc
    return captures if not captures.is_empty() else quiet

func _piece_color(p: String) -> String:
    return "w" if p == p.to_upper() else "b"

func _checker_color(p: String) -> String:
    return "w" if p.to_lower() == "w" else "b"

func _inside(r: int, c: int) -> bool:
    return r >= 0 and r < 8 and c >= 0 and c < 8

func _square_name(i: int) -> String:
    return "abcdefgh"[i%8] + str(8-i/8)

func _find_best_move(b: Array, color: String, rights: String, ep: int, depth: int) -> Dictionary:
    var moves := _legal_chess(b,color,rights,ep) if mode == "chess" else _legal_checkers(b,color)
    if moves.is_empty(): return {}
    moves.shuffle()
    var maximizing := color == "w"
    var best: Dictionary = moves[0]
    var best_score := -INF if maximizing else INF
    for m in moves:
        var next := b.duplicate()
        if mode == "chess":
            _apply_chess_to(next,m,color)
        else:
            _apply_checker_to(next,m,color)
        var score := _search(next,"b" if color == "w" else "w",depth-1,-INF,INF)
        if (maximizing and score > best_score) or (not maximizing and score < best_score):
            best_score = score
            best = m
    return best

func _search(b: Array, color: String, depth: int, alpha: float, beta: float) -> float:
    var moves := _legal_chess(b,color,castling,en_passant) if mode == "chess" else _legal_checkers(b,color)
    if depth <= 0 or moves.is_empty():
        return _evaluate(b)
    var maximizing := color == "w"
    var best := -INF if maximizing else INF
    for m in moves:
        var next := b.duplicate()
        if mode == "chess":
            _apply_chess_to(next,m,color)
        else:
            _apply_checker_to(next,m,color)
        var score := _search(next,"b" if color == "w" else "w",depth-1,alpha,beta)
        if maximizing:
            best = maxf(best,score)
            alpha = maxf(alpha,best)
        else:
            best = minf(best,score)
            beta = minf(beta,best)
        if beta <= alpha: break
    return best

func _evaluate(b: Array) -> float:
    var score := 0.0
    for i in range(64):
        var p: String = b[i]
        if p == ".": continue
        if mode == "chess":
            var v := float(VALUES[p.to_upper()])
            var advance := (6-i/8) if p == p.to_upper() else (i/8-1)
            if p.to_upper() == "P": v += float(advance)*5.0
            score += v if p == p.to_upper() else -v
        else:
            var king := p == "W" or p == "B"
            var v := float(CHECKER_VALUE) * (2.7 if king else 1.0)
            var advance := 7-i/8 if p.to_lower() == "w" else i/8
            v += float(advance)*2.0
            score += v if p.to_lower() == "w" else -v
    return score

func _apply_checker_to(b: Array, m: Dictionary, color: String) -> void:
    var p: String = b[int(m.from)]
    b[int(m.from)] = "."
    for cap in m.get("captures",[]): b[int(cap)] = "."
    var dest := int(m.to)
    if p == "w" and dest/8 == 0: p = "W"
    if p == "b" and dest/8 == 7: p = "B"
    b[dest] = p

func _process(_delta: float) -> void:
    pass
