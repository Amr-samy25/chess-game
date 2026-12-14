"""Terminal UI: draws the board, reads moves, rejects illegal input and announces results.

Default mode: chess symbols on coloured squares.
--ascii mode: plain letters without colours (use it if symbols render incorrectly).
"""

import os
import sys

from game import FILES, SIZE, WHITE, parse_square, action_to_str, square_name

# Filled symbols for both colours (we colour them ourselves). \ufe0e forces text style for the pawn.
SYMBOLS = {"k": "♚", "q": "♛", "r": "♜", "b": "♝", "n": "♞", "p": "♟\ufe0e"}
RESET = "\033[0m"
LIGHT, DARK = "\033[48;5;223m", "\033[48;5;137m"
LIGHT_LAST, DARK_LAST = "\033[48;5;185m", "\033[48;5;142m"  # last-move highlight
WHITE_PIECE, BLACK_PIECE = "\033[38;5;231m", "\033[38;5;16m"

ascii_mode = False


class QuitGame(Exception):
    """Raised when the player quits so the program can exit cleanly."""


def setup(use_ascii):
    """Prepare the terminal (Windows needs a nudge for colours and UTF-8)."""
    global ascii_mode
    ascii_mode = use_ascii
    if os.name == "nt":
        os.system("")  # enables ANSI colour codes on Windows
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass


# ---------- Drawing ----------
def cell(piece, r, c, last_move):
    """Text for a single square."""
    if ascii_mode:
        return f" {piece} "
    light = (r + c) % 2 == 0
    if (r, c) in last_move:
        bg = LIGHT_LAST if light else DARK_LAST
    else:
        bg = LIGHT if light else DARK
    if piece == ".":
        return f"{bg}   {RESET}"
    colour = WHITE_PIECE if piece.isupper() else BLACK_PIECE
    return f"{bg}{colour} {SYMBOLS[piece.lower()]} {RESET}"


def print_board(state, last_move=None):
    """Draw the board with rank numbers on both sides and files below."""
    last = set(last_move) if last_move else set()
    print()
    for r in range(SIZE):
        row = "".join(cell(state.board[r][c], r, c, last) for c in range(SIZE))
        print(f" {SIZE - r} {row} {SIZE - r}")
    print("   " + "".join(f" {f} " for f in FILES) + "\n")


def show_status(game, state):
    """Print whose turn it is, plus CHECK! when applicable."""
    text = ("White" if state.turn == WHITE else "Black") + " to move"
    print(text + ("  -  CHECK!" if game.is_check(state) else ""))


def announce_result(game, state):
    print("=" * 40)
    print(game.describe_outcome(state))
    print("=" * 40)


def describe(action):
    """Action as text. Example: e2 -> e4"""
    (r1, c1), (r2, c2) = action
    return f"{square_name(r1, c1)} -> {square_name(r2, c2)}"


# ---------- Input ----------
HELP = f"""Type a move as <from> <to>, e.g.  e2 e4  (or e2e4).
Files are {FILES[0]}-{FILES[-1]} (left to right), ranks 1-{SIZE} (bottom to top).
Commands: moves = list legal moves | help | quit"""


def read_move(text):
    """Parse 'e2 e4' or 'e2e4' into ((from), (to)). Returns an error message string on bad input."""
    parts = text.lower().replace("-", " ").split()
    if len(parts) == 1 and len(parts[0]) == 4:
        parts = [parts[0][:2], parts[0][2:]]
    if len(parts) != 2:
        return "Invalid format. Type a move like:  e2 e4"
    squares = [parse_square(p) for p in parts]
    for part, square in zip(parts, squares):
        if square is None:
            return f"'{part}' is not a valid square (letter {FILES[0]}-{FILES[-1]} + number 1-{SIZE})."
    return (squares[0], squares[1])


def ask_move(game, state):
    """Ask until the player enters a legal move."""
    legal = game.legal_actions(state)
    side = "White" if state.turn == WHITE else "Black"
    while True:
        try:
            text = input(f"{side}, your move > ").strip().lower()
        except EOFError:
            raise QuitGame
        if text in ("quit", "exit", "q"):
            raise QuitGame
        if text == "help":
            print(HELP)
        elif text == "moves":
            print("Legal moves: " + ", ".join(sorted(action_to_str(a) for a in legal)))
        else:
            move = read_move(text)
            if isinstance(move, str):
                print("  x " + move)
            elif move not in legal:
                print("  x " + game.explain_illegal(state, move))
            else:
                return move


def ask_choice(question, options):
    """Numbered menu: returns the option whose number the user typed."""
    while True:
        print(question)
        for i, option in enumerate(options, 1):
            print(f"  {i}) {option}")
        try:
            answer = input("> ").strip()
        except EOFError:
            raise QuitGame
        if answer.isdigit() and 1 <= int(answer) <= len(options):
            return options[int(answer) - 1]
        print("  x Type one of the numbers shown.\n")
