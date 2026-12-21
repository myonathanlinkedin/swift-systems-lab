public struct FenwickTree {
    public var size: Int
    public var tree: [Int]   // 1‑based indexing
    
    public init(_ n: Int) {
        precondition(n > 0, "FenwickTree size must be positive")
        self.size = n
        self.tree = Array(repeating: 0, count: n + 1)
    }
    
    // Add `delta` to element at `index` (0‑based)
    public mutating func add(index: Int, delta: Int) {
        precondition(index >= 0 && index < size, "Index out of bounds")
        var i = index + 1
        while i <= size {
            tree[i] += delta
            i += i & -i
        }
    }
    
    // Prefix sum of elements [0, index] (0‑based, inclusive)
    public func prefixSum(_ index: Int) -> Int {
        precondition(index >= 0 && index < size, "Index out of bounds")
        var i = index + 1
        var result = 0
        while i > 0 {
            result += tree[i]
            i -= i & -i
        }
        return result
    }
    
    // Sum of elements in range [left, right] (both inclusive, 0‑based)
    public func rangeSum(_ left: Int, _ right: Int) -> Int {
        precondition(left <= right && left >= 0 && right < size, "Invalid range")
        let rightSum = prefixSum(right)
        let leftSum = left > 0 ? prefixSum(left - 1) : 0
        return rightSum - leftSum
    }
}

// Simple deterministic random number generator for reproducible tests
public struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    
    public init(seed: UInt64) {
        // Zero seed would freeze Xorshift; replace with a non‑zero constant
        self.state = seed != 0 ? seed : 0xdeadbeefcafebabe
    }
    
    public mutating func next() -> UInt64 {
        // Xorshift64* algorithm
        var x = state
        x ^= x >> 12
        x ^= x << 25
        x ^= x >> 27
        state = x
        return x &* 2685821657736338717
    }
}
