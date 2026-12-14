extends SceneTree

const Game = preload("res://scripts/main.gd")

func _initialize() -> void:
    var game = Game.new()

    game.mode = "chess"
    var chess := game._new_chess_board()
    assert(game._legal_chess(chess, "w", "KQkq", -1).size() == 20, "Chess opening must have 20 legal moves")

    var castle_board := []
    for i in range(64):
        castle_board.append(".")
    castle_board[60] = "K"
    castle_board[4] = "k"
    castle_board[63] = "R"
    var castle_moves := game._pseudo_chess(castle_board, "w", "K", -1)
    var castle_found := false
    for move in castle_moves:
        if move.from == 60 and move.to == 62 and move.get("castle", "") == "K":
            castle_found = true
    assert(castle_found, "Castling must be available with the correct rook")
    castle_board[63] = "r"
    castle_moves = game._pseudo_chess(castle_board, "w", "K", -1)
    castle_found = false
    for move in castle_moves:
        if move.from == 60 and move.to == 62:
            castle_found = true
    assert(not castle_found, "Castling must not use the opponent's rook")

    var king_capture_board := []
    for i in range(64):
        king_capture_board.append(".")
    king_capture_board[60] = "K"
    king_capture_board[4] = "k"
    king_capture_board[12] = "R"
    var rook_moves := game._legal_chess(king_capture_board, "w", "", -1)
    for move in rook_moves:
        assert(move.to != 4, "A king must never be captured as a legal move")

    game.mode = "checkers"
    var checkers := game._new_checkers_board()
    assert(game._legal_checkers(checkers, "w").size() == 7, "Checkers opening must have 7 legal moves")

    var capture_board := []
    for i in range(64):
        capture_board.append(".")
    capture_board[44] = "w"
    capture_board[35] = "b"
    capture_board[17] = "b"
    capture_board[42] = "w"
    var captures := game._legal_checkers(capture_board, "w")
    assert(captures.size() == 1, "Mandatory capture must suppress quiet moves")
    assert(captures[0].captures.size() == 2, "A complete multi-capture sequence must be generated")
    assert(captures[0].to == 8, "Multi-capture must end on its final landing square")

    var backward_board := []
    for i in range(64):
        backward_board.append(".")
    backward_board[26] = "w"
    backward_board[35] = "b"
    var backward := game._legal_checkers(backward_board, "w")
    assert(not backward.is_empty(), "A man must be able to capture backwards")

    var king_board := []
    for i in range(64):
        king_board.append(".")
    king_board[35] = "W"
    king_board[26] = "b"
    var king_moves := game._legal_checkers(king_board, "w")
    var landing_squares := []
    for move in king_moves:
        landing_squares.append(move.to)
    assert(landing_squares.has(17) and landing_squares.has(8), "Flying king must be able to land beyond a captured piece")

    var promotion_board := []
    for i in range(64):
        promotion_board.append(".")
    promotion_board[9] = "w"
    var promotion := {"from": 9, "to": 0, "captures": []}
    game._apply_checker_to(promotion_board, promotion, "w")
    assert(promotion_board[0] == "W", "A man reaching the back rank must be crowned")

    print("PASS: chess opening, checkers opening, mandatory/maximal multi-capture, backward capture, flying kings, promotion")
    quit(0)
