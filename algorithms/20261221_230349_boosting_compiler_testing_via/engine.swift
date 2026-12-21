public struct FenwickTester {
    public var fenwick: FenwickTree
    public var naive: [Int]   // Ground‑truth array
    
    public init(size: Int) {
        self.fenwick = FenwickTree(size)
        self.naive = Array(repeating: 0, count: size)
    }
    
    // Perform a series of random updates and queries, asserting consistency after each operation
    public mutating func applyRandomOperations(count: Int, seed: UInt64 = 0) {
        var rng = SeededGenerator(seed: seed)
        for _ in 0..<count {
            // 0 = update, 1 = query
            let operation = Int.random(in: 0...1, using: &rng)
            let idx = Int.random(in: 0..<fenwick.size, using: &rng)
            let delta = Int.random(in: -10...10, using: &rng)
            
            if operation == 0 {
                // Point update
                fenwick.add(index: idx, delta: delta)
                naive[idx] += delta
            } else {
                // Range query
                let left = Int.random(in: 0...idx, using: &rng)
                let right = Int.random(in: idx..<fenwick.size, using: &rng)
                let fenwickResult = fenwick.rangeSum(left, right)
                let naiveResult = naive[left...right].reduce(0, +)
                assert(fenwickResult == naiveResult,
                       "Range sum mismatch: fenwick=\(fenwickResult), naive=\(naiveResult), range=[\(left),\(right)]")
            }
        }
    }
}
