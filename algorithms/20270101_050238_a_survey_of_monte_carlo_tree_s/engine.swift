import Foundation

// Node of the MCTS tree
public final class MCTSNode<State: GameState> {
    public let state: State
    public weak var parent: MCTSNode?
    public let move: State.Move?               // Move that led from parent to this node
    public var visits: Int = 0
    public var totalValue: Double = 0.0
    public var children: [State.Move: MCTSNode] = [:]
    public var untriedMoves: [State.Move]

    public init(state: State, parent: MCTSNode?, move: State.Move?) {
        self.state = state
        self.parent = parent
        self.move = move
        self.untriedMoves = state.possibleMoves()
    }

    // UCT value used during selection
    public func uctValue(parentVisits: Int, explorationConstant: Double) -> Double {
        if visits == 0 {
            return Double.infinity
        }
        let exploitation = totalValue / Double(visits)
        let logParent = log(Double(max(parentVisits, 1)))
        let exploration = explorationConstant * sqrt(logParent / Double(visits))
        return exploitation + exploration
    }

    // Return the child with the highest UCT value
    public func bestChild(explorationConstant: Double) -> MCTSNode {
        let parentVisits = self.visits
        return children.values.max {
            $0.uctValue(parentVisits: parentVisits, explorationConstant: explorationConstant) <
            $1.uctValue(parentVisits: parentVisits, explorationConstant: explorationConstant)
        }!
    }
}

// Monte Carlo Tree Search engine
public struct MCTS<State: GameState, RNG: RandomNumberGenerator> {
    public let iterations: Int
    public let explorationConstant: Double
    public var rng: RNG

    public init(iterations: Int = 1000,
                explorationConstant: Double = 1.414,
                rng: RNG) {
        self.iterations = iterations
        self.explorationConstant = explorationConstant
        self.rng = rng
    }

    // Run MCTS from the given root state and return the most promising move
    public mutating func run(rootState: State) -> State.Move? {
        let rootNode = MCTSNode(state: rootState, parent: nil, move: nil)

        for _ in 0..<iterations {
            // ----- Selection -----
            var node: MCTSNode = rootNode
            while node.untriedMoves.isEmpty && !node.state.isTerminal() {
                node = node.bestChild(explorationConstant: explorationConstant)
            }

            // ----- Expansion -----
            if !node.untriedMoves.isEmpty && !node.state.isTerminal() {
                let move = node.untriedMoves.removeLast()
                let childState = node.state.apply(move)
                let childNode = MCTSNode(state: childState, parent: node, move: move)
                node.children[move] = childNode
                node = childNode
            }

            // ----- Simulation -----
            var simState = node.state
            while !simState.isTerminal() {
                let possible = simState.possibleMoves()
                let idx = Int.random(in: 0..<possible.count, using: &rng)
                let move = possible[idx]
                simState = simState.apply(move)
            }
            var result = simState.evaluate()   // from player 1's perspective

            // ----- Backpropagation -----
            var backNode: MCTSNode? = node
            var value = result
            while let bn = backNode {
                bn.visits += 1
                bn.totalValue += value
                // Switch perspective for the parent node
                value = -value
                backNode = bn.parent
            }
        }

        // Choose the move with the highest visit count
        if rootNode.children.isEmpty {
            return nil
        }
        let best = rootNode.children.max { a, b in a.value.visits < b.value.visits }!
        return best.key
    }
}
