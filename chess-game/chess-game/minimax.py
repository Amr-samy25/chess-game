"""Minimax search with alpha-beta pruning, move ordering and iterative deepening.

This module knows nothing about chess. It only uses the game interface:
player, legal_actions, result, is_terminal, utility, action_priority
plus an evaluation function passed in from outside.

  - MAX (White) wants the highest value, MIN (Black) the lowest.
  - At depth 0 the position is scored by the evaluation function.
  - Alpha-beta cuts branches that cannot change the decision.
  - Captures are searched first, which makes pruning more effective.
  - Iterative deepening searches depth 1, 2, 3... until the maximum depth or the
    time limit is reached, then uses the best move of the last completed depth.
"""

import random
import time

WIN = 100_000
INF = float("inf")


class OutOfTime(Exception):
    """Raised to abort a deep search when the time limit is reached."""


class Searcher:
    def __init__(self, game, evaluate, time_limit):
        self.game = game
        self.evaluate = evaluate
        self.deadline = time.perf_counter() + time_limit if time_limit else None
        self.nodes = 0

    def ordered_moves(self, state):
        """Legal moves, highest priority (captures) first."""
        moves = self.game.legal_actions(state)
        moves.sort(key=lambda a: self.game.action_priority(state, a), reverse=True)
        return moves

    def minimax(self, state, depth, alpha, beta, is_max):
        """Value of a state. `depth` is the remaining depth."""
        self.nodes += 1
        # Checking the clock is slow, so only do it every 200 nodes
        if self.deadline and self.nodes % 200 == 0 and time.perf_counter() > self.deadline:
            raise OutOfTime

        # Game over: faster mates score higher, slower losses score higher
        if self.game.is_terminal(state):
            return self.game.utility(state) * (WIN + depth)
        if depth == 0:
            return self.evaluate(state)

        if is_max:
            best = -INF
            for move in self.ordered_moves(state):
                best = max(best, self.minimax(self.game.result(state, move), depth - 1, alpha, beta, False))
                alpha = max(alpha, best)
                if alpha >= beta:
                    break
            return best
        best = INF
        for move in self.ordered_moves(state):
            best = min(best, self.minimax(self.game.result(state, move), depth - 1, alpha, beta, True))
            beta = min(beta, best)
            if alpha >= beta:
                break
        return best


def best_move(game, state, evaluate, max_depth, time_limit=None):
    """Return the best move for the player to move."""
    moves = game.legal_actions(state)
    random.shuffle(moves)  # vary play between games when moves are equal
    moves.sort(key=lambda a: game.action_priority(state, a), reverse=True)
    is_max = game.player(state) == game.max_player
    searcher = Searcher(game, evaluate, time_limit)

    best = moves[0]  # fallback if time runs out before depth 1 completes
    for depth in range(1, max_depth + 1):
        best_value = -INF if is_max else INF
        depth_best = None
        alpha, beta = -INF, INF
        try:
            for move in moves:
                value = searcher.minimax(game.result(state, move), depth - 1, alpha, beta, not is_max)
                if is_max and value > best_value:
                    best_value, depth_best, alpha = value, move, value
                elif not is_max and value < best_value:
                    best_value, depth_best, beta = value, move, value
        except OutOfTime:
            break  # discard the unfinished depth
        best = depth_best
        moves.remove(best)
        moves.insert(0, best)  # search the best move first at the next depth
        if abs(best_value) >= WIN:
            break  # forced mate found
    return best
