# Chess Game

A terminal chess game written in pure Python, with a Minimax AI (alpha-beta pruning, move ordering and iterative deepening). Play against the computer, watch two AIs play each other, or play against a friend on the same keyboard.

## Features

- Full 8x8 board with colour squares and chess symbols (or plain ASCII mode)
- Three game modes: **Human vs AI**, **AI vs AI**, **Human vs Human**
- Three AI difficulty levels: easy, medium, hard
- Legal-move validation with clear explanations for illegal moves
- Check detection, checkmate, stalemate, threefold repetition, insufficient material and 100-move limit draws
- Automatic pawn promotion to queen
- No third-party dependencies

## Requirements

- Python 3.8 or newer
- A terminal that supports UTF-8 and ANSI colours (VS Code's terminal, Windows Terminal, macOS Terminal, most Linux terminals)

## Getting started

```bash
git clone https://github.com/<your-username>/chess-game.git
cd chess-game
python main.py
```

If the chess symbols or colours look wrong in your terminal, use the plain-letter mode:

```bash
python main.py --ascii
```

## How to play

Enter moves as `<from> <to>`, for example `e2 e4` (or `e2e4`).

| Command | Description |
|---------|-------------|
| `moves` | List all legal moves |
| `help`  | Show input help |
| `quit`  | Exit the game |

In ASCII mode, uppercase letters are White and lowercase letters are Black (`K` king, `Q` queen, `R` rook, `B` bishop, `N` knight, `P` pawn).

## AI difficulty

| Level  | Search depth | Notes |
|--------|--------------|-------|
| easy   | 1            | Plays a random move 30% of the time |
| medium | 3            | Thinks for up to 1 second |
| hard   | 6            | Thinks for up to 1 second |

## Project structure

```
chess-game/
├── main.py         # Entry point: menus, players, game loop
├── game.py         # Chess rules and the game interface
├── minimax.py      # Minimax + alpha-beta search (independent of chess)
├── evaluation.py   # Position evaluation function
├── ui.py           # Terminal drawing and input handling
└── tests/          # Unit tests
```

## Rules differences

This is a simplified version of chess:

- No castling
- No en passant
- Pawns always promote to a queen

## Running the tests

```bash
python -m unittest discover -s tests -v
```

## License

Released under the [MIT License](LICENSE).
