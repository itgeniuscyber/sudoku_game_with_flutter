import 'dart:async';
import 'dart:math';
import 'dart:collection';
import 'package:flutter/foundation.dart';

enum Difficulty { easy, medium, hard, random }

class Position {
  final int row;
  final int col;
  const Position(this.row, this.col);
  @override
  bool operator ==(Object other) => other is Position && other.row == row && other.col == col;
  @override
  int get hashCode => Object.hash(row, col);
  @override
  String toString() => '($row,$col)';
}

class Cell {
  final Position pos;
  bool fixed;
  int? value;
  final Set<int> notes;
  Cell({required this.pos, this.fixed = false, this.value, Set<int>? notes}) : notes = notes ?? <int>{};
  Cell copy() => Cell(pos: pos, fixed: fixed, value: value, notes: Set.of(notes));
}

class SudokuBoard {
  final Map<Position, Cell> cells;
  final Map<int, Set<int>> rowValues;
  final Map<int, Set<int>> colValues;
  final Map<int, Set<int>> boxValues;
  SudokuBoard._(this.cells, this.rowValues, this.colValues, this.boxValues);
  factory SudokuBoard.empty() {
    final cells = <Position, Cell>{};
    final row = <int, Set<int>>{};
    final col = <int, Set<int>>{};
    final box = <int, Set<int>>{};
    for (var r = 0; r < 9; r++) {
      row[r] = <int>{};
      for (var c = 0; c < 9; c++) {
        col[c] = col[c] ?? <int>{};
        final p = Position(r, c);
        cells[p] = Cell(pos: p);
      }
    }
    for (var i = 0; i < 9; i++) {
      box[i] = <int>{};
    }
    return SudokuBoard._(cells, row, col, box);
  }
  factory SudokuBoard.fromGiven(Map<Position, int> given) {
    final board = SudokuBoard.empty();
    for (final entry in given.entries) {
      board.setValue(entry.key, entry.value, fixed: true);
    }
    return board;
  }
  int boxIndex(Position p) => (p.row ~/ 3) * 3 + (p.col ~/ 3);
  Set<int> candidates(Position p) {
    if (cells[p]!.value != null) return <int>{};
    final used = <int>{}
      ..addAll(rowValues[p.row]!)
      ..addAll(colValues[p.col]!)
      ..addAll(boxValues[boxIndex(p)]!);
    final all = <int>{for (var n = 1; n <= 9; n++) n};
    all.removeAll(used);
    return all;
  }
  bool hasConflict(Position p) {
    final v = cells[p]!.value;
    if (v == null) return false;
    for (var c = 0; c < 9; c++) {
      final other = cells[Position(p.row, c)]!;
      if (other.pos != p && other.value == v) return true;
    }
    for (var r = 0; r < 9; r++) {
      final other = cells[Position(r, p.col)]!;
      if (other.pos != p && other.value == v) return true;
    }
    final br = (p.row ~/ 3) * 3;
    final bc = (p.col ~/ 3) * 3;
    for (var r = br; r < br + 3; r++) {
      for (var c = bc; c < bc + 3; c++) {
        final other = cells[Position(r, c)]!;
        if (other.pos != p && other.value == v) return true;
      }
    }
    return false;
  }
  void setValue(Position p, int? v, {bool fixed = false}) {
    final cell = cells[p]!;
    final old = cell.value;
    if (old != null) {
      rowValues[p.row]!.remove(old);
      colValues[p.col]!.remove(old);
      boxValues[boxIndex(p)]!.remove(old);
    }
    cell.value = v;
    cell.fixed = fixed || cell.fixed;
    if (v != null) {
      rowValues[p.row]!.add(v);
      colValues[p.col]!.add(v);
      boxValues[boxIndex(p)]!.add(v);
    }
  }
  bool isSolved() => cells.values.every((c) => c.value != null);
  Iterable<Position> emptyPositions() => cells.values.where((c) => c.value == null).map((c) => c.pos);
  Position? nextEmptyMinCandidates(Random rng) {
    Position? best;
    int bestCount = 10;
    for (final p in emptyPositions()) {
      final count = candidates(p).length;
      if (count == 0) return p;
      if (count < bestCount || (count == bestCount && rng.nextBool())) {
        best = p;
        bestCount = count;
      }
    }
    return best;
  }
  SudokuBoard copy() {
    final ncells = <Position, Cell>{};
    for (final e in cells.entries) {
      ncells[e.key] = e.value.copy();
    }
    final nrow = <int, Set<int>>{};
    final ncol = <int, Set<int>>{};
    final nbox = <int, Set<int>>{};
    for (var i = 0; i < 9; i++) {
      nrow[i] = Set.of(rowValues[i]!);
      ncol[i] = Set.of(colValues[i]!);
      nbox[i] = Set.of(boxValues[i]!);
    }
    return SudokuBoard._(ncells, nrow, ncol, nbox);
  }
}

class Stack<T> {
  final Queue<T> _q = Queue<T>();
  void push(T v) => _q.addLast(v);
  T pop() => _q.removeLast();
  bool get isEmpty => _q.isEmpty;
}

class SudokuSolver {
  final Random rng;
  SudokuSolver({Random? rng}) : rng = rng ?? Random();
  bool solve(SudokuBoard board) {
    final stack = Stack<_Frame>();
    Position? pos = board.nextEmptyMinCandidates(rng);
    if (pos == null) return true;
    stack.push(_Frame(pos, _order(board.candidates(pos))));
    while (true) {
      if (stack.isEmpty) return true;
      final top = stack.pop();
      if (top.options.isEmpty) {
        board.setValue(top.pos, null);
        continue;
      }
      final v = top.options.removeFirst();
      if (_isValid(board, top.pos, v)) {
        board.setValue(top.pos, v);
        final next = board.nextEmptyMinCandidates(rng);
        if (next == null) return true;
        stack.push(top);
        stack.push(_Frame(next, _order(board.candidates(next))));
      } else {
        stack.push(top);
      }
    }
  }
  int countSolutions(SudokuBoard board, int limit) {
    var count = 0;
    bool backtrack(SudokuBoard b) {
      if (count >= limit) return true;
      final pos = b.nextEmptyMinCandidates(rng);
      if (pos == null) {
        count++;
        return false;
      }
      final opts = _order(b.candidates(pos));
      while (opts.isNotEmpty) {
        final v = opts.removeFirst();
        if (_isValid(b, pos, v)) {
          b.setValue(pos, v);
          final stop = backtrack(b);
          if (stop) return true;
          b.setValue(pos, null);
        }
      }
      return false;
    }
    backtrack(board.copy());
    return count;
  }
  bool _isValid(SudokuBoard board, Position p, int v) {
    return !board.rowValues[p.row]!.contains(v) && !board.colValues[p.col]!.contains(v) && !board.boxValues[board.boxIndex(p)]!.contains(v);
  }
  Queue<int> _order(Set<int> set) {
    final q = Queue<int>();
    final items = set.toList(growable: false);
    for (var i = items.length - 1; i >= 0; i--) {
      final j = rng.nextInt(i + 1);
      final t = items[i];
      items[i] = items[j];
      items[j] = t;
    }
    for (final v in items) {
      q.addLast(v);
    }
    return q;
  }
}

class SudokuGenerator {
  final Random rng;
  SudokuGenerator({Random? rng}) : rng = rng ?? Random();
  SudokuBoard solvedBoard() {
    final b = SudokuBoard.empty();
    SudokuSolver(rng: rng).solve(b);
    return b;
  }
  SudokuBoard generate(int removals) {
    final full = solvedBoard();
    final positions = Queue<Position>();
    for (final p in full.cells.keys) {
      positions.addLast(p);
    }
    final shuffled = Queue<Position>();
    final list = positions.toList(growable: false);
    for (var i = list.length - 1; i >= 0; i--) {
      final j = rng.nextInt(i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
    for (final p in list) {
      shuffled.addLast(p);
    }
    var removed = 0;
    final solver = SudokuSolver(rng: rng);
    while (shuffled.isNotEmpty && removed < removals) {
      final p = shuffled.removeFirst();
      if (full.cells[p]!.value == null || full.cells[p]!.fixed) continue;
      final v = full.cells[p]!.value;
      full.setValue(p, null);
      final count = solver.countSolutions(full.copy(), 2);
      if (count == 1) {
        removed++;
      } else {
        full.setValue(p, v);
      }
    }
    for (final c in full.cells.values) {
      c.fixed = c.value != null;
    }
    return full;
  }
  Map<Position, int> toPuzzleMap(SudokuBoard b) {
    final m = <Position, int>{};
    for (final c in b.cells.values) {
      if (c.value != null) {
        m[c.pos] = c.value!;
      }
    }
    return m;
  }
}

class _Frame {
  final Position pos;
  final Queue<int> options;
  _Frame(this.pos, this.options);
}

class PuzzlePresets {
  static Map<Position, int> easy() {
    const s = '530070000600195000098000060800060003400803001700020006060000280000419005000080079';
    final m = <Position, int>{};
    var idx = 0;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        final ch = s[idx++];
        final d = int.tryParse(ch);
        if (d != null && d != 0) m[Position(r, c)] = d;
      }
    }
    return m;
  }
  static Map<Position, int> medium() {
    const s = '100200300090000040000309000000000700006000500009000000000603000030000060008002001';
    final m = <Position, int>{};
    var idx = 0;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        final ch = s[idx++];
        final d = int.tryParse(ch);
        if (d != null && d != 0) m[Position(r, c)] = d;
      }
    }
    return m;
  }
  static Map<Position, int> hard() {
    const s = '000000907000420180000705026100904000050000040000507009920108000034059000507000000';
    final m = <Position, int>{};
    var idx = 0;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        final ch = s[idx++];
        final d = int.tryParse(ch);
        if (d != null && d != 0) m[Position(r, c)] = d;
      }
    }
    return m;
  }
}

class SudokuState extends ChangeNotifier {
  SudokuBoard board;
  Position? selected;
  int mistakes = 0;
  int hints = 3; // Starting hints
  final List<SudokuBoard> _history = [];
  final List<SudokuBoard> _redoStack = [];
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  String get timerText {
    final minutes = _elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = _elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  int get progress {
    final filledCells = board.cells.values.where((c) => c.value != null).length;
    final totalCells = board.cells.length;
    return ((filledCells / totalCells) * 100).toInt();
  }

  SudokuState(this.board) {
    _history.add(board.copy());
  }
  void select(Position? p) {
    selected = p;
    notifyListeners();
  }
  void setValue(int v, {bool isHint = false}) {
    if (selected == null) return;
    final c = board.cells[selected]!;
    if (c.fixed) return;

    final solution = board.copy();
    SudokuSolver().solve(solution);
    final correctValue = solution.cells[selected]!.value;

    if (v != correctValue && !isHint) {
      mistakes++;
    }

    _history.add(board.copy());
    _redoStack.clear();
    board.setValue(selected!, v);
    notifyListeners();
  }
  void clearSelected() {
    if (selected == null) return;
    final c = board.cells[selected]!;
    if (c.fixed) return;
    board.setValue(selected!, null);
    notifyListeners();
  }
  void newPuzzle(Map<Position, int> given) {
    board = SudokuBoard.fromGiven(given);
    selected = null;
    mistakes = 0;
    hints = 3;
    _history.clear();
    _redoStack.clear();
    _history.add(board.copy());
    resetTimer();
    startTimer();
    notifyListeners();
  }
  void solve() {
    _history.add(board.copy());
    _redoStack.clear();
    SudokuSolver().solve(board);
    stopTimer();
    notifyListeners();
  }

  void undo() {
    if (_history.length > 1) {
      _redoStack.add(_history.removeLast());
      board = _history.last.copy();
      notifyListeners();
    }
  }

  void redo() {
    if (_redoStack.isNotEmpty) {
      _history.add(_redoStack.removeLast());
      board = _history.last.copy();
      notifyListeners();
    }
  }

  void useHint() {
    if (hints > 0 && selected != null) {
      final solution = board.copy();
      SudokuSolver().solve(solution);
      final solutionValue = solution.cells[selected]!.value;
      if (solutionValue != null) {
        setValue(solutionValue, isHint: true);
        hints--;
        notifyListeners();
      }
    }
  }

  void startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed += const Duration(seconds: 1);
      notifyListeners();
    });
  }

  void stopTimer() {
    _timer?.cancel();
  }

  void resetTimer() {
    _timer?.cancel();
    _elapsed = Duration.zero;
  }
}