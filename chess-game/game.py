"""Chess rules (8x8, simplified): no castling, no en passant, auto-queen promotion.

This module contains rules only: no printing and no AI. The UI and the AI talk to
the game through the Chess class at the bottom of the file (the "game interface").

Representation
  board  : tuple of 8 strings of 8 characters. Row 0 is rank 8 (top), row 7 is rank 1.
           Uppercase = white (K Q R B N P), lowercase = black, '.' = empty square.
  state  : board + side to move + ply count + position history (for repetition).
  action : ((from_row, from_col), (to_row, to_col))

Game ends by checkmate, stalemate, threefold repetition, insufficient material,
or after MAX_PLIES half-moves (draw).
"""

WHITE, BLACK = "white", "black"
SIZE = 8
FILES = "abcdefgh"
MAX_PLIES = 200  # 100 moves per side, then the game is drawn

START_BOARD = (
    "rnbqkbnr",
    "pppppppp",
    "........",
    "........",
    "........",
    "........",
    "PPPPPPPP",
    "RNBQKBNR",
)

# Movement vectors as (d_row, d_col)
KNIGHT = ((-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1))
KING = ((-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1))
STRAIGHT = ((-1, 0), (1, 0), (0, -1), (0, 1))
DIAGONAL = ((-1, -1), (-1, 1), (1, -1), (1, 1))

# Piece values used only for move ordering (not for evaluation)
CAPTURE_VALUE = {"p": 1, "n": 3, "b": 3, "r": 5, "q": 9, "k": 10}


# ---------- Square helpers ----------
def square_name(row, col):
    """(row, col) -> 'a1' style name. Example: (7, 0) -> 'a1'."""
    return FILES[col] + str(SIZE - row)


def parse_square(text):
    """'e2' -> (6, 4). Returns None if the text is not a valid square."""
    if len(text) != 2 or text[0] not in FILES or not text[1].isdigit():
        return None
    if not 1 <= int(text[1]) <= SIZE:
        return None
    return (SIZE - int(text[1]), FILES.index(text[0]))


def action_to_str(action):
    """Action -> text. Example: 'e2e4'."""
    (r1, c1), (r2, c2) = action
    return square_name(r1, c1) + square_name(r2, c2)


# ---------- Move generation ----------
def on_board(r, c):
    return 0 <= r < SIZE and 0 <= c < SIZE


def can_land(piece_on_target, white):
    """A piece may land on an empty square or on an enemy piece."""
    return piece_on_target == "." or piece_on_target.isupper() != white


def pseudo_moves(board, white):
    """All moves allowed by piece movement rules (may leave own king in check)."""
    moves = []
    for r in range(SIZE):
        for c in range(SIZE):
            piece = board[r][c]
            if piece == "." or piece.isupper() != white:
                continue
            kind = piece.lower()
            if kind == "p":
                pawn_moves(board, r, c, white, moves)
            elif kind in "nk":
                for dr, dc in (KNIGHT if kind == "n" else KING):
                    nr, nc = r + dr, c + dc
                    if on_board(nr, nc) and can_land(board[nr][nc], white):
                        moves.append(((r, c), (nr, nc)))
            else:
                dirs = STRAIGHT if kind == "r" else DIAGONAL if kind == "b" else STRAIGHT + DIAGONAL
                for dr, dc in dirs:
                    nr, nc = r + dr, c + dc
                    while on_board(nr, nc) and can_land(board[nr][nc], white):
                        moves.append(((r, c), (nr, nc)))
                        if board[nr][nc] != ".":
                            break  # captured a piece: stop sliding
                        nr, nc = nr + dr, nc + dc
    return moves


def pawn_moves(board, r, c, white, moves):
    """Pawn moves: one step, two steps from the start row, diagonal captures."""
    step = -1 if white else 1
    start_row = SIZE - 2 if white else 1
    nr = r + step
    if not on_board(nr, c):
        return
    if board[nr][c] == ".":
        moves.append(((r, c), (nr, c)))
        two = r + 2 * step
        if r == start_row and board[two][c] == ".":
            moves.append(((r, c), (two, c)))
    for dc in (-1, 1):
        nc = c + dc
        if on_board(nr, nc) and board[nr][nc] != "." and board[nr][nc].isupper() != white:
            moves.append(((r, c), (nr, nc)))


# ---------- Check detection ----------
def attacked(board, r, c, by_white):
    """Is square (r, c) attacked by the given side? Looks outward from the square."""

    def mine(letter):
        return letter.upper() if by_white else letter

    # Pawns: a white pawn attacks the squares diagonally above it
    pr = r + 1 if by_white else r - 1
    for pc in (c - 1, c + 1):
        if on_board(pr, pc) and board[pr][pc] == mine("p"):
            return True
    # Knights and kings
    for steps, letter in ((KNIGHT, "n"), (KING, "k")):
        for dr, dc in steps:
            nr, nc = r + dr, c + dc
            if on_board(nr, nc) and board[nr][nc] == mine(letter):
                return True
    # Rooks, bishops, queens: walk each direction until the first piece
    for dirs, letters in ((STRAIGHT, mine("r") + mine("q")), (DIAGONAL, mine("b") + mine("q"))):
        for dr, dc in dirs:
            nr, nc = r + dr, c + dc
            while on_board(nr, nc):
                if board[nr][nc] != ".":
                    if board[nr][nc] in letters:
                        return True
                    break
                nr, nc = nr + dr, nc + dc
    return False


def in_check(board, white):
    """Is the king of the given colour in check?"""
    king = "K" if white else "k"
    for r in range(SIZE):
        c = board[r].find(king)
        if c != -1:
            return attacked(board, r, c, not white)
    return False


# ---------- Applying moves ----------
def make_move(board, action):
    """Return a new board after the move (the old board is never modified)."""
    (r1, c1), (r2, c2) = action
    piece = board[r1][c1]
    if piece == "P" and r2 == 0:
        piece = "Q"
    elif piece == "p" and r2 == SIZE - 1:
        piece = "q"
    rows = [list(row) for row in board]
    rows[r1][c1] = "."
    rows[r2][c2] = piece
    return tuple("".join(row) for row in rows)


def not_enough_material(board):
    """Only kings, or kings plus a single knight/bishop: checkmate is impossible."""
    others = [p.lower() for row in board for p in row if p not in ".kK"]
    return len(others) == 0 or (len(others) == 1 and others[0] in "nb")


# ---------- State and game interface ----------
class State:
    """Game state at a single moment."""

    def __init__(self, board, turn, ply, history):
        self.board = board
        self.turn = turn
        self.ply = ply
        self.history = history  # positions since the last capture/pawn move (repetition)
        self.legal = None       # cached legal moves


class Chess:
    """Game interface used by the AI and the UI."""

    max_player = WHITE  # utility is always from White's point of view

    def initial_state(self):
        return State(START_BOARD, WHITE, 0, ((START_BOARD, WHITE),))

    def player(self, state):
        return state.turn

    def legal_actions(self, state):
        """All legal moves: piece moves that do not leave the own king in check."""
        if state.legal is None:
            white = state.turn == WHITE
            state.legal = [a for a in pseudo_moves(state.board, white)
                           if not in_check(make_move(state.board, a), white)]
        return list(state.legal)

    def result(self, state, action):
        """State after performing the action."""
        other = BLACK if state.turn == WHITE else WHITE
        board = make_move(state.board, action)
        (r1, c1), (r2, c2) = action
        irreversible = state.board[r1][c1] in "Pp" or state.board[r2][c2] != "."
        key = (board, other)
        history = (key,) if irreversible else state.history + (key,)
        return State(board, other, state.ply + 1, history)

    def repeated(self, state):
        """Same position (and side to move) seen three times."""
        return state.history.count((state.board, state.turn)) >= 3

    def is_terminal(self, state):
        if state.ply >= MAX_PLIES or not_enough_material(state.board) or self.repeated(state):
            return True
        return not self.legal_actions(state)

    def utility(self, state):
        """+1 White wins, -1 Black wins, 0 draw."""
        if not self.legal_actions(state) and self.is_check(state):
            return -1 if state.turn == WHITE else 1
        return 0

    # ----- Helpers for the UI and move ordering -----
    def is_check(self, state):
        return in_check(state.board, state.turn == WHITE)

    def action_priority(self, state, action):
        """Higher = searched first. Captures first (big victim, small attacker)."""
        (r1, c1), (r2, c2) = action
        victim = state.board[r2][c2]
        if victim == ".":
            return 0
        return 100 + 10 * CAPTURE_VALUE[victim.lower()] - CAPTURE_VALUE[state.board[r1][c1].lower()]

    def describe_outcome(self, state):
        if not self.legal_actions(state):
            if self.is_check(state):
                return "Checkmate! " + ("Black" if state.turn == WHITE else "White") + " wins."
            return "Stalemate - draw."
        if self.repeated(state):
            return "Draw - the same position happened 3 times."
        if not_enough_material(state.board):
            return "Draw - not enough pieces to checkmate."
        return f"Draw - {MAX_PLIES} half-moves reached."

    def explain_illegal(self, state, action):
        """Human-readable reason why a move is not allowed."""
        white = state.turn == WHITE
        (r1, c1), (r2, c2) = action
        piece, target = state.board[r1][c1], state.board[r2][c2]
        if piece == ".":
            return f"There is no piece on {square_name(r1, c1)}."
        if piece.isupper() != white:
            return f"The piece on {square_name(r1, c1)} is not yours."
        if target != "." and target.isupper() == white:
            return "You cannot capture your own piece."
        if action in pseudo_moves(state.board, white):
            return "That move would leave your king in check."
        return "That piece cannot move like that."
