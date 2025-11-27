import 'package:flutter/material.dart';
import '../logic/sudoku.dart';

class SudokuPage extends StatefulWidget {
  final Difficulty difficulty;
  const SudokuPage({super.key, required this.difficulty});
  @override
  State<SudokuPage> createState() => _SudokuPageState();
}

class _SudokuPageState extends State<SudokuPage> {
  late SudokuState state;

  @override
  void initState() {
    super.initState();
    state = SudokuState(SudokuBoard.fromGiven(_getPuzzle(widget.difficulty)));
    state.startTimer();
  }

  Map<Position, int> _getPuzzle(Difficulty difficulty) {
    switch (difficulty) {
      case Difficulty.easy:
        return PuzzlePresets.easy();
      case Difficulty.medium:
        return PuzzlePresets.medium();
      case Difficulty.hard:
        return PuzzlePresets.hard();
      case Difficulty.random:
        final gen = SudokuGenerator();
        final b = gen.generate(45);
        return gen.toPuzzleMap(b);
    }
  }

  void _newGame() {
    state.newPuzzle(_getPuzzle(widget.difficulty));
  }

  @override
  void dispose() {
    state.stopTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.difficulty.name[0].toUpperCase() + widget.difficulty.name.substring(1)),
        actions: [
          Center(
            child: Text(state.timerText, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const SizedBox(height: 12),
                _buildGameInfo(cs),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(4),
                        child: _buildGrid(cs),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildKeypad(cs),
                const SizedBox(height: 12),
                _buildControls(cs),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildControls(ColorScheme cs) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildControlButton(cs, 'Undo', Icons.undo, state.undo),
        _buildControlButton(cs, 'Redo', Icons.redo, state.redo),
        _buildControlButton(cs, 'Hint', Icons.lightbulb_outline, () {
          if (state.hints > 0) {
            state.useHint();
          } else {
            _showNoHintsDialog();
          }
        }),
        _buildControlButton(cs, 'Reset', Icons.refresh, _showResetDialog),
      ],
    );
  }

  Widget _buildControlButton(ColorScheme cs, String label, IconData icon, VoidCallback onPressed) {
    return Column(
      children: [
        IconButton(onPressed: onPressed, icon: Icon(icon), iconSize: 30),
        Text(label, style: TextStyle(fontSize: 12, color: cs.onSurface.withAlpha(178))),
      ],
    );
  }

  Widget _buildGrid(ColorScheme cs) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 9,
      ),
      itemCount: 81,
      itemBuilder: (context, i) {
        final r = i ~/ 9;
        final c = i % 9;
        final p = Position(r, c);
        final cell = state.board.cells[p]!;
        final selected = state.selected == p;
        final inSameRow = state.selected?.row == r;
        final inSameCol = state.selected?.col == c;
        final inSameBox =
            state.selected != null &&
            state.board.boxIndex(state.selected!) == state.board.boxIndex(p);
        final conflict = state.board.hasConflict(p);
        final base = selected
            ? cs.primaryContainer
            : (inSameRow || inSameCol || inSameBox)
            ? cs.surfaceContainerHighest
            : cs.surface;
        final textColor = conflict
            ? cs.error
            : (cell.fixed ? cs.onSurface : cs.primary);
        final thickTop = r % 3 == 0;
        final thickLeft = c % 3 == 0;
        final thickRight = c % 3 == 2;
        final thickBottom = r % 3 == 2;
        return InkWell(
          onTap: () => state.select(p),
          child: Container(
            decoration: BoxDecoration(
              color: base,
              border: Border(
                top: BorderSide(
                  width: thickTop ? 2 : 0.5,
                  color: cs.outlineVariant,
                ),
                left: BorderSide(
                  width: thickLeft ? 2 : 0.5,
                  color: cs.outlineVariant,
                ),
                right: BorderSide(
                  width: thickRight ? 2 : 0.5,
                  color: cs.outlineVariant,
                ),
                bottom: BorderSide(
                  width: thickBottom ? 2 : 0.5,
                  color: cs.outlineVariant,
                ),
              ),
            ),
            child: Center(
              child: Text(
                cell.value?.toString() ?? '',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: cell.fixed ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showNoHintsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No Hints Left'),
        content: const Text('You have used all your hints for this puzzle.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Game'),
        content: const Text('Are you sure you want to reset the game? Your progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _newGame();
              Navigator.of(context).pop();
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Widget _buildGameInfo(ColorScheme cs) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildInfoItem(cs, 'Hints', '${state.hints}', Icons.lightbulb_outline, Colors.yellow),
        _buildInfoItem(cs, 'Mistakes', '${state.mistakes}', Icons.error_outline, Colors.red),
        _buildInfoItem(cs, 'Progress', '${state.progress}%', Icons.check_circle_outline, Colors.green),
      ],
    );
  }

  Widget _buildInfoItem(ColorScheme cs, String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 30),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 12, color: cs.onSurface.withAlpha(178))),
      ],
    );
  }

  Widget _buildKeypad(ColorScheme cs) {
    return Column(
      children: [
        Row(
          children: List.generate(
            5,
            (i) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                child: FilledButton(
                  onPressed: () => state.setValue(i + 1),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text('${i + 1}'),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            ...List.generate(
              4,
              (i) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                  child: FilledButton(
                    onPressed: () => state.setValue(i + 6),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('${i + 6}'),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                child: FilledButton(
                  onPressed: state.clearSelected,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Icon(Icons.backspace_outlined),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
