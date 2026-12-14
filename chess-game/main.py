"""Entry point.  Run with:  python main.py   (or  python main.py --ascii)

Supports Human vs AI, AI vs AI and Human vs Human, with three AI difficulty levels.
"""

import random
import sys
import time

import ui
from evaluation import evaluate
from game import BLACK, WHITE, Chess
from minimax import best_move

# depth = how many plies the AI looks ahead, seconds = maximum thinking time
LEVELS = {
    "easy":   {"depth": 1, "random_chance": 0.3, "seconds": None},  # plays randomly 30% of the time
    "medium": {"depth": 3, "random_chance": 0.0, "seconds": 1.0},
    "hard":   {"depth": 6, "random_chance": 0.0, "seconds": 1.0},
}


class Human:
    """Human player: reads moves from the keyboard."""

    def __init__(self, name):
        self.name, self.is_ai = name, False

    def choose(self, game, state):
        return ui.ask_move(game, state)


class AI:
    """Computer player: picks moves with minimax according to the difficulty level."""

    def __init__(self, level):
        self.name, self.is_ai = f"AI ({level})", True
        self.cfg = LEVELS[level]

    def choose(self, game, state):
        if random.random() < self.cfg["random_chance"]:
            return random.choice(game.legal_actions(state))
        return best_move(game, state, evaluate, self.cfg["depth"], self.cfg["seconds"])


def choose_players():
    """Menus -> {WHITE: player, BLACK: player}."""
    mode = ui.ask_choice("Game mode:", ["Human vs AI", "AI vs AI", "Human vs Human"])
    if mode == "Human vs Human":
        return {WHITE: Human("White"), BLACK: Human("Black")}
    levels = list(LEVELS)
    if mode == "Human vs AI":
        ai = AI(ui.ask_choice("\nAI difficulty:", levels))
        side = ui.ask_choice("\nYou play as:", ["White (moves first)", "Black"])
        human = Human("You")
        return {WHITE: human, BLACK: ai} if side.startswith("White") else {WHITE: ai, BLACK: human}
    white = AI(ui.ask_choice("\nWhite AI difficulty:", levels))
    black = AI(ui.ask_choice("\nBlack AI difficulty:", levels))
    return {WHITE: white, BLACK: black}


def play(game, players):
    """Main game loop: alternate turns until the game ends."""
    state = game.initial_state()
    ui.print_board(state)
    while not game.is_terminal(state):
        ui.show_status(game, state)
        player = players[game.player(state)]
        if player.is_ai:
            start = time.perf_counter()
            action = player.choose(game, state)
            print(f"{player.name} plays {ui.describe(action)}  ({time.perf_counter() - start:.2f}s)")
            if all(p.is_ai for p in players.values()):
                time.sleep(0.7)  # short pause so AI vs AI is watchable
        else:
            action = player.choose(game, state)
        state = game.result(state, action)
        ui.print_board(state, action)
    ui.announce_result(game, state)


def main():
    ui.setup(use_ascii="--ascii" in sys.argv)
    game = Chess()
    print("=" * 40 + "\n        8x8 CHESS  (Minimax AI)\n" + "=" * 40)
    print("Type 'help' during your turn.\n")
    try:
        while True:
            play(game, choose_players())
            if ui.ask_choice("\nPlay again?", ["Yes", "No"]) == "No":
                break
    except (ui.QuitGame, KeyboardInterrupt):
        print("\nGoodbye!")


if __name__ == "__main__":
    main()
