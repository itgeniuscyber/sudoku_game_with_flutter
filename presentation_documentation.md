## Sudoku Game: A Demonstration of Modern Data Structures and Algorithms

### **1. Introduction**

This project is a fully functional Sudoku game built using Flutter and Dart. Beyond being an engaging game, its architecture was intentionally designed to showcase fundamental computer science concepts, adhering to the challenge of implementing complex logic without relying on traditional arrays.

This presentation will walk through the core data structures and algorithms that power the game, from the representation of the board itself to the AI that can solve any puzzle.

---

### **2. Core Data Structures: Beyond the Array**

The assignment required demonstrating data structures exclusive of arrays. To meet this, the game's foundation is built on more abstract and powerful collections like `Map` and `List` (used as a `Stack`).

#### **A. The Game Board: `Map<Position, Cell>`**

Instead of a conventional 2D array to represent the 9x9 grid, we chose a `Map`. This approach provides a more descriptive and flexible structure.

*   **Structure:** The board is a `Map` where the **key** is a custom `Position` object (containing `row` and `col` coordinates) and the **value** is a `Cell` object (containing the digit, its fixed status, etc.).

*   **Why it's better:**
    *   **Readability:** Accessing a cell is explicit and clear: `board.cells[Position(3, 4)]`. This is less prone to off-by-one errors than `board[3][4]`.
    *   **Flexibility:** This model could easily be extended to non-standard board shapes (e.g., hexagonal Sudoku) where a 2D array would be impractical.
    *   **Adherence to Requirements:** It directly fulfills the "exclusive of arrays" constraint by using a key-value data structure.

*   **Code Snippet (`lib/logic/sudoku.dart`):**
    ```dart
    // A custom class to define a cell's coordinates
    class Position {
      final int row;
      final int col;
      // ... constructor and equality checks
    }

    // The main board class
    class SudokuBoard {
      // The board is a Map, not a 2D array
      final Map<Position, Cell> cells;

      SudokuBoard(this.cells);
    }
    ```

#### **B. Undo/Redo Functionality: The `Stack` Data Structure**

The ability to undo and redo moves is a perfect real-world application of the **Stack** data structure (LIFO - Last-In, First-Out). We implement this using two `List` objects that act as stacks.

*   **`_history` Stack:** Every time a player makes a move, the new state of the board is **pushed** onto the `_history` stack.
*   **`_redoStack`:** When the player undoes a move, the current state is **popped** from `_history` and pushed onto the `_redoStack`.
*   **Redo Action:** If the player redoes a move, the state is popped from `_redoStack` and pushed back onto `_history`.

*   **Code Snippet (`lib/logic/sudoku.dart`):**
    ```dart
    class SudokuState extends ChangeNotifier {
      // ... other properties

      // Two lists used as Stacks for history tracking
      final List<SudokuBoard> _history = [];
      final List<SudokuBoard> _redoStack = [];

      // Method to add a move to the history
      void _recordMove() {
        _history.add(board.copy());
        _redoStack.clear(); // A new move clears the redo history
      }

      // The undo method implements a "pop" from history
      void undo() {
        if (_history.length > 1) {
          _redoStack.add(_history.removeLast()); // Pop from history, push to redo
          board = _history.last.copy();
          notifyListeners();
        }
      }

      // The redo method implements a "pop" from the redo stack
      void redo() {
        if (_redoStack.isNotEmpty) {
          _history.add(_redoStack.removeLast()); // Pop from redo, push to history
          board = _history.last.copy();
          notifyListeners();
        }
      }
    }
    ```

---

### **3. Core Algorithms: The Brains of the Game**

The game's logic is driven by powerful and classic computer science algorithms.

#### **A. The Puzzle Solver: A Backtracking Algorithm**

The "Solve" feature uses a **backtracking algorithm**, a refined form of brute-force search. It's a recursive technique that incrementally builds a solution and abandons a path as soon as it determines it cannot be completed.

*   **How it Works (Depth-First Search):**
    1.  **Find:** Locate the next empty cell on the board. If no cells are empty, the puzzle is solved (this is the **base case** of the recursion).
    2.  **Try:** For the empty cell, try placing each valid number (1 through 9).
    3.  **Check:** For each number, check if it violates Sudoku rules (i.e., if it conflicts with any "peer" cells in the same row, column, or 3x3 box).
    4.  **Recurse:** If the number is valid, recursively call the solve function on the updated board.
    5.  **Backtrack:** If the recursive call fails (returns `false`), it means this path was a dead end. The algorithm "backtracks" by resetting the cell to empty and trying the next number.
    6.  **Succeed:** If the recursive call succeeds (returns `true`), it means a solution was found, and that success is passed all the way up the call stack.

*   **Code Snippet (`lib/logic/sudoku.dart`):**
    ```dart
    class SudokuSolver {
      bool solve(SudokuBoard board) {
        final Position? empty = board.findEmpty();
        if (empty == null) {
          return true; // Base case: puzzle is solved
        }

        for (int i = 1; i <= 9; i++) {
          board.cells[empty]!.value = i; // Try a number

          if (!board.hasConflict(empty)) { // Check if valid
            if (solve(board)) { // Recurse
              return true; // Solution found!
            }
          }
        }

        board.cells[empty]!.value = null; // Backtrack: reset the cell
        return false; // No solution found down this path
      }
    }
    ```

#### **B. Puzzle Generation: A Randomized Algorithm**

To generate new puzzles of varying difficulty, the game uses a two-step randomized algorithm.

1.  **Generate a Full Solution:** It first creates a complete, valid Sudoku grid by running a **randomized backtracking solver**. The randomization is achieved by shuffling the list of numbers (1-9) it attempts to place in each cell. This ensures the generated solution is different every time.
2.  **"Poke Holes" in the Solution:** After a full grid is created, the algorithm iterates through the cells and removes a certain number of digits. The number of digits removed determines the puzzle's difficulty (e.g., more removed digits for a "Hard" puzzle). This process must ensure the puzzle remains solvable with a unique solution.

*   **Code Snippet (`lib/logic/sudoku.dart`):**
    ```dart
    class SudokuGenerator {
      SudokuBoard generate(int emptyCells) {
        final board = SudokuBoard.empty();
        _fill(board); // Step 1: Generate a full solution

        // Step 2: Poke holes
        final positions = board.cells.keys.toList();
        positions.shuffle();
        for (int i = 0; i < emptyCells; i++) {
          board.cells[positions[i]]!.value = null;
          board.cells[positions[i]]!.fixed = false;
        }
        // ...
        return board;
      }

      // A randomized backtracking filler
      bool _fill(SudokuBoard board) {
        final Position? empty = board.findEmpty();
        if (empty == null) return true;

        final options = [1, 2, 3, 4, 5, 6, 7, 8, 9]..shuffle(); // Randomization!
        for (final val in options) {
          // ... backtracking logic similar to the solver
        }
        return false;
      }
    }
    ```

---
### **4. Conclusion**

This Sudoku project successfully demonstrates the application of core computer science principles in a practical application. By leveraging a `Map` for the game board, implementing a `Stack` for state management, and building upon foundational algorithms like **backtracking**, we have created a robust and feature-rich game that meets the specified academic requirements.
