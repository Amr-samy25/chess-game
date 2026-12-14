import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from evaluation import evaluate
from game import Chess, parse_square, square_name
from minimax import best_move


def perft(game, state, depth):
    if depth == 0:
        return 1
    return sum(perft(game, game.result(state, a), depth - 1) for a in game.legal_actions(state))


def move(text):
    return parse_square(text[:2]), parse_square(text[2:])


class ChessTests(unittest.TestCase):
    def setUp(self):
        self.game = Chess()
        self.start = self.game.initial_state()

    def test_squares_roundtrip(self):
        self.assertEqual(parse_square("e2"), (6, 4))
        self.assertEqual(square_name(6, 4), "e2")
        self.assertIsNone(parse_square("z9"))

    def test_perft(self):
        # Matches standard chess up to depth 4 (no castling / en passant possible yet)
        self.assertEqual(perft(self.game, self.start, 1), 20)
        self.assertEqual(perft(self.game, self.start, 2), 400)
        self.assertEqual(perft(self.game, self.start, 3), 8902)

    def test_fools_mate(self):
        state = self.start
        for m in ("f2f3", "e7e5", "g2g4", "d8h4"):
            self.assertIn(move(m), self.game.legal_actions(state))
            state = self.game.result(state, move(m))
        self.assertTrue(self.game.is_terminal(state))
        self.assertEqual(self.game.utility(state), -1)
        self.assertIn("Black wins", self.game.describe_outcome(state))

    def test_evaluation_symmetric_at_start(self):
        self.assertEqual(evaluate(self.start), 0)

    def test_ai_returns_legal_move(self):
        action = best_move(self.game, self.start, evaluate, 2)
        self.assertIn(action, self.game.legal_actions(self.start))


if __name__ == "__main__":
    unittest.main()
