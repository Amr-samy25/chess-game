"""Static evaluation: positive = White is better, negative = Black is better.

Used by the AI at the search horizon. Three components:
  1. Material : pawn 100, knight 300, bishop 300, rook 500, queen 900
  2. Centre   : knights, bishops and queens are worth more near the middle
  3. Pawns    : a bonus for every step a pawn has advanced
"""

from game import SIZE

# King is 0: it can't be captured; checkmate is handled in the search.
VALUES = {"p": 100, "n": 300, "b": 300, "r": 500, "q": 900, "k": 0}


def evaluate(state):
    score = 0
    for r in range(SIZE):
        for c in range(SIZE):
            piece = state.board[r][c]
            if piece == ".":
                continue
            kind = piece.lower()
            value = VALUES[kind]
            if kind in "nbq":
                # Distance from the edge: 0 on the border, up to 24 in the centre
                value += 4 * (min(r, SIZE - 1 - r) + min(c, SIZE - 1 - c))
            elif kind == "p":
                steps = (SIZE - 2 - r) if piece.isupper() else (r - 1)
                value += 10 * steps
            score += value if piece.isupper() else -value
    return score
