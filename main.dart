import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const BuscaminasApp());
}

class BuscaminasApp extends StatelessWidget {
  const BuscaminasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Buscaminas Flutter',
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: const MainMenuScreen(),
    );
  }
}

class CellModel {
  bool isMine;
  bool isRevealed;
  bool isFlagged;
  int adjacentMines;

  CellModel({this.isMine = false})
      : isRevealed = false,
        isFlagged = false,
        adjacentMines = 0;
}

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Buscaminas Flutter',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            const Text(
              'Selecciona dificultad y empieza a jugar.',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GameScreen(
                    size: 6,
                    mines: 6,
                  ),
                ),
              ),
              child: const Text('Fácil'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GameScreen(
                    size: 8,
                    mines: 12,
                  ),
                ),
              ),
              child: const Text('Medio'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GameScreen(
                    size: 10,
                    mines: 18,
                  ),
                ),
              ),
              child: const Text('Difícil'),
            ),
          ],
        ),
      ),
    );
  }
}

class GameScreen extends StatefulWidget {
  final int size;
  final int mines;

  const GameScreen({super.key, required this.size, required this.mines});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<List<CellModel>> board;
  bool gameOver = false;
  bool hasWon = false;
  int flaggedCount = 0;

  @override
  void initState() {
    super.initState();
    _initializeBoard();
  }

  void _initializeBoard() {
    board = List.generate(
      widget.size,
      (_) => List.generate(widget.size, (_) => CellModel()),
    );
    gameOver = false;
    hasWon = false;
    flaggedCount = 0;
    _placeMines();
    _calculateAdjacentCounts();
  }

  void _placeMines() {
    final random = Random();
    final totalCells = widget.size * widget.size;
    final minePositions = <int>{};

    while (minePositions.length < widget.mines) {
      minePositions.add(random.nextInt(totalCells));
    }

    for (final position in minePositions) {
      final row = position ~/ widget.size;
      final col = position % widget.size;
      board[row][col].isMine = true;
    }
  }

  void _calculateAdjacentCounts() {
    for (int row = 0; row < widget.size; row++) {
      for (int col = 0; col < widget.size; col++) {
        if (board[row][col].isMine) {
          continue;
        }
        int count = 0;
        for (int dr = -1; dr <= 1; dr++) {
          for (int dc = -1; dc <= 1; dc++) {
            if (dr == 0 && dc == 0) continue;
            final newRow = row + dr;
            final newCol = col + dc;
            if (_isValidCell(newRow, newCol) && board[newRow][newCol].isMine) {
              count++;
            }
          }
        }
        board[row][col].adjacentMines = count;
      }
    }
  }

  bool _isValidCell(int row, int col) {
    return row >= 0 && row < widget.size && col >= 0 && col < widget.size;
  }

  void _revealCell(int row, int col) {
    if (gameOver) return;
    final cell = board[row][col];
    if (cell.isFlagged || cell.isRevealed) return;

    setState(() {
      cell.isRevealed = true;
      if (cell.isMine) {
        gameOver = true;
        hasWon = false;
        _revealAllMines();
        _showEndDialog('Perdiste', '¡Has explotado una mina!');
        return;
      }

      if (cell.adjacentMines == 0) {
        _revealEmptyNeighbors(row, col);
      }

      if (_checkForWin()) {
        gameOver = true;
        hasWon = true;
        _showEndDialog('¡Ganaste!', 'Has despejado el tablero.');
      }
    });
  }

  void _revealEmptyNeighbors(int row, int col) {
    final queue = <List<int>>[[row, col]];
    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      final r = current[0];
      final c = current[1];

      for (int dr = -1; dr <= 1; dr++) {
        for (int dc = -1; dc <= 1; dc++) {
          final nr = r + dr;
          final nc = c + dc;
          if (!_isValidCell(nr, nc)) continue;
          final neighbor = board[nr][nc];
          if (neighbor.isRevealed || neighbor.isMine || neighbor.isFlagged) continue;

          neighbor.isRevealed = true;
          if (neighbor.adjacentMines == 0) {
            queue.add([nr, nc]);
          }
        }
      }
    }
  }

  void _revealAllMines() {
    for (final row in board) {
      for (final cell in row) {
        if (cell.isMine) {
          cell.isRevealed = true;
        }
      }
    }
  }

  bool _checkForWin() {
    for (final row in board) {
      for (final cell in row) {
        if (!cell.isMine && !cell.isRevealed) {
          return false;
        }
      }
    }
    return true;
  }

  void _toggleFlag(int row, int col) {
    if (gameOver) return;
    final cell = board[row][col];
    if (cell.isRevealed) return;

    setState(() {
      cell.isFlagged = !cell.isFlagged;
      flaggedCount += cell.isFlagged ? 1 : -1;
    });
  }

  Future<void> _showEndDialog(String title, String message) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(_initializeBoard);
              },
              child: const Text('Reiniciar'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Salir'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final remainingFlags = (widget.mines - flaggedCount).clamp(0, widget.mines);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscaminas'),
        actions: [
          IconButton(
            onPressed: _initializeBoard,
            icon: const Icon(Icons.refresh),
            tooltip: 'Reiniciar',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Minas: ${widget.mines}'),
                Text('Banderas: $flaggedCount'),
                Text('Restantes: $remainingFlags'),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: widget.size,
                childAspectRatio: 1,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: widget.size * widget.size,
              itemBuilder: (context, index) {
                final row = index ~/ widget.size;
                final col = index % widget.size;
                final cell = board[row][col];
                final isRevealed = cell.isRevealed;
                final isFlagged = cell.isFlagged;

                Color background;
                Widget content = const SizedBox.shrink();

                if (isRevealed) {
                  background = cell.isMine ? Colors.redAccent : Colors.grey.shade300;
                  if (cell.isMine) {
                    content = const Text('💣', style: TextStyle(fontSize: 24));
                  } else if (cell.adjacentMines > 0) {
                    content = Text(
                      '${cell.adjacentMines}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _numberColor(cell.adjacentMines),
                      ),
                    );
                  }
                } else {
                  background = isFlagged ? Colors.orange.shade700 : Colors.blue.shade700;
                  if (isFlagged) {
                    content = const Text('🚩', style: TextStyle(fontSize: 24));
                  }
                }

                return GestureDetector(
                  onTap: () => _revealCell(row, col),
                  onLongPress: () => _toggleFlag(row, col),
                  child: Container(
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black87),
                    ),
                    child: Center(child: content),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  onPressed: _initializeBoard,
                  child: const Text('Reiniciar'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Volver'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _numberColor(int number) {
    switch (number) {
      case 1:
        return Colors.blue;
      case 2:
        return Colors.green.shade700;
      case 3:
        return Colors.red.shade700;
      case 4:
        return Colors.deepPurple;
      default:
        return Colors.black;
    }
  }
}
