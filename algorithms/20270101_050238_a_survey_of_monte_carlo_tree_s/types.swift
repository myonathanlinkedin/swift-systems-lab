import Foundation

public protocol GameState {
    associatedtype Move: Hashable
    func isTerminal() -> Bool
    func currentPlayer() -> Int
    func possibleMoves() -> [Move]
    func apply(_ move: Move) -> Self
    func evaluate() -> Double   // Evaluation from the perspective of player 1 (value >0 means player 1 wins)
}

// Tic‑Tac‑Toe implementation used for testing
public struct TicTacToeState: GameState {
    public typealias Move = Int          // board index 0…8
    public var board: [Int]              // 0 = empty, 1 = X (player 1), -1 = O (player -1)
    public var player: Int               // player to move: 1 or -1

    public init(board: [Int] = Array(repeating: 0, count: 9), player: Int = 1) {
        self.board = board
        self.player = player
    }

    public func isTerminal() -> Bool {
        return checkWinner() != nil || possibleMoves().isEmpty
    }

    public func currentPlayer() -> Int {
        return player
    }

    public func possibleMoves() -> [Move] {
        var moves: [Move] = []
        for i in 0..<board.count where board[i] == 0 {
            moves.append(i)
        }
        return moves
    }

    public func apply(_ move: Move) -> TicTacToeState {
        var newBoard = board
        newBoard[move] = player
        return TicTacToeState(board: newBoard, player: -player)
    }

    public func evaluate() -> Double {
        if let winner = checkWinner() {
            return winner == 1 ? 1.0 : -1.0
        }
        return 0.0   // draw
    }

    func checkWinner() -> Int? {
        let lines = [
            [0,1,2], [3,4,5], [6,7,8],    // rows
            [0,3,6], [1,4,7], [2,5,8],    // columns
            [0,4,8], [2,4,6]              // diagonals
        ]
        for line in lines {
            let sum = board[line[0]] + board[line[1]] + board[line[2]]
            if sum == 3 { return 1 }
            if sum == -3 { return -1 }
        }
        return nil
    }
}

// Simple deterministic random number generator for reproducible tests
public struct LCG: RandomNumberGenerator {
    public var state: UInt64

    public init(seed: UInt64) {
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        // Parameters from Numerical Recipes
        state = 2862933555777941757 &* state &+ 3037000493
        return state
    }
}
