import Foundation

// MARK: - Core Types

/// Represents a block (leaf) in the hierarchical B‑Tree index for a run.
/// It stores the key range covered by the block and the slice indices into the run's storage arrays.
public struct RunBlock {
    public var minKey: Int
    public var maxKey: Int
    public var startIdx: Int   // inclusive
    public var endIdx: Int     // exclusive
    
    public init(minKey: Int, maxKey: Int, startIdx: Int, endIdx: Int) {
        self.minKey = minKey
        self.maxKey = maxKey
        self.startIdx = startIdx
        self.endIdx = endIdx
    }
}

/// Immutable sorted run produced by flushing the memtable.
/// It contains parallel arrays of keys and values and a hierarchical B‑Tree index built as a flat list of `RunBlock`s.
public struct Run {
    public var keys: [Int]          // strictly increasing
    public var values: [String]     // aligned with `keys`
    public var blocks: [RunBlock]   // hierarchical index
    
    /// Block size determines the fan‑out of the hierarchical index.
    public static let blockSize = 4
    
    public init(keys: [Int], values: [String]) {
        precondition(keys.count == values.count, "Keys and values must have equal length")
        self.keys = keys
        self.values = values
        self.blocks = Run.buildBlocks(from: keys)
    }
    
    // MARK: - Index Construction
    
    private static func buildBlocks(from keys: [Int]) -> [RunBlock] {
        guard !keys.isEmpty else { return [] }
        var result: [RunBlock] = []
        var start = 0
        while start < keys.count {
            let end = min(start + blockSize, keys.count)
            let blockKeys = keys[start..<end]
            let block = RunBlock(
                minKey: blockKeys.first!,
                maxKey: blockKeys.last!,
                startIdx: start,
                endIdx: end
            )
            result.append(block)
            start = end
        }
        return result
    }
    
    // MARK: - Range Search
    
    /// Returns all `(key, value)` pairs whose keys lie in `[low, high]` (inclusive).
    /// The returned array is sorted by key.
    public func range(low: Int, high: Int) -> [(Int, String)] {
        guard !keys.isEmpty else { return [] }
        // Locate the first block that could contain `low`.
        var blockIdx = Run.lowerBoundBlock(blocks: blocks, key: low)
        var results: [(Int, String)] = []
        while blockIdx < blocks.count {
            let block = blocks[blockIdx]
            // If the block's minimum key is already greater than `high`, we can stop.
            if block.minKey > high { break }
            // Scan the keys inside the block.
            for i in block.startIdx..<block.endIdx {
                let k = keys[i]
                if k < low { continue }
                if k > high { break }
                results.append((k, values[i]))
            }
            blockIdx += 1
        }
        return results
    }
    
    // Binary search over blocks to find the first block whose `maxKey` >= `key`.
    private static func lowerBoundBlock(blocks: [RunBlock], key: Int) -> Int {
        var lo = 0
        var hi = blocks.count
        while lo < hi {
            let mid = (lo + hi) >> 1
            if blocks[mid].maxKey < key {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        return lo
    }
}

// MARK: - LSM HB‑Tree Core Structure

/// The LSM HB‑Tree combines a mutable memtable with a sequence of immutable runs.
/// Each run carries a hierarchical B‑Tree index (`RunBlock`s) to accelerate range queries.
public struct LSMHBTree {
    // Public API uses `Int` keys and `String` values for simplicity.
    public var memtable: [Int: String] = [:]   // newest writes
    public var runs: [Run] = []                // newest run at index 0
    
    /// Threshold at which the memtable is flushed to a new run.
    public static let memtableFlushThreshold = 5
    
    // MARK: - Mutating Operations
    
    /// Inserts or updates the value for `key`.
    public mutating func insert(key: Int, value: String) {
        memtable[key] = value
        if memtable.count >= LSMHBTree.memtableFlushThreshold {
            flush()
        }
    }
    
    /// Flushes the current memtable into an immutable sorted run and clears the memtable.
    public mutating func flush() {
        guard !memtable.isEmpty else { return }
        // Sort keys to obtain a monotonic sequence.
        let sortedPairs = memtable.sorted { $0.key < $1.key }
        let keys = sortedPairs.map { $0.key }
        let values = sortedPairs.map { $0.value }
        let newRun = Run(keys: keys, values: values)
        runs.insert(newRun, at: 0)   // prepend; newest run first
        memtable.removeAll(keepingCapacity: true)
    }
    
    // MARK: - Query Operations
    
    /// Returns the values for all keys in the inclusive range `[low, high]`,
    /// ordered by key. For duplicate keys, the most recent value (memtable > newer runs) is kept.
    public func rangeQuery(low: Int, high: Int) -> [String] {
        guard low <= high else { return [] }
        var seen = Set<Int>()
        var resultPairs: [(Int, String)] = []
        
        // 1. Scan memtable (newest source).
        for (k, v) in memtable where k >= low && k <= high {
            if !seen.contains(k) {
                seen.insert(k)
                resultPairs.append((k, v))
            }
        }
        
        // 2. Scan runs from newest to oldest.
        for run in runs {
            let candidates = run.range(low: low, high: high)
            for (k, v) in candidates where !seen.contains(k) {
                seen.insert(k)
                resultPairs.append((k, v))
            }
        }
        
        // 3. Sort the collected pairs by key to satisfy ordered output.
        resultPairs.sort { $0.0 < $1.0 }
        return resultPairs.map { $0.1 }
    }
}
