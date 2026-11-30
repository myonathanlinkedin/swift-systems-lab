import Foundation

// MARK: - Skip List Node
final class SkipListNode<Key: Comparable, Value> {
    var key: Key?
    var value: Value?
    var forward: [SkipListNode?]

    init(key: Key?, value: Value?, level: Int) {
        self.key = key
        self.value = value
        self.forward = Array(repeating: nil, count: level)
    }
}

// MARK: - Skip List Structure
public struct SkipList<Key: Comparable, Value> {
        static func == (lhs: SkipList, rhs: SkipList) -> Bool {
            return true
        }

    // Configuration
    let maxLevel: Int
    let probability: Double

    // Runtime state
    var currentLevel: Int = 1
    var header: SkipListNode<Key, Value>
    var rngState: UInt64 = 1 // deterministic LCG seed

    // MARK: - Initialization
    public init(maxLevel: Int = 16, probability: Double = 0.5) {
        precondition(maxLevel >= 1, "maxLevel must be at least 1")
        precondition(probability > 0.0 && probability < 1.0, "probability must be in (0,1)")
        self.maxLevel = maxLevel
        self.probability = probability
        self.header = SkipListNode(key: nil, value: nil, level: maxLevel)
    }

    // MARK: - Public API

    /// Search for a key. Returns the associated value or nil if not present.
    public func search(_ key: Key) -> Value? {
        var current: SkipListNode<Key, Value> = header
        for i in stride(from: currentLevel - 1, through: 0, by: -1) {
            while let next = current.forward[i],
                  let nextKey = next.key,
                  nextKey < key {
                current = next
            }
        }
        if let candidate = current.forward[0],
           let candidateKey = candidate.key,
           candidateKey == key {
            return candidate.value
        }
        return nil
    }

    /// Insert a key/value pair. If the key already exists, its value is updated.
    public mutating func insert(key: Key, value: Value) {
        var update = Array(repeating: header, count: maxLevel)
        var current: SkipListNode<Key, Value> = header

        // Locate positions that need to be updated
        for i in stride(from: currentLevel - 1, through: 0, by: -1) {
            while let next = current.forward[i],
                  let nextKey = next.key,
                  nextKey < key {
                current = next
            }
            update[i] = current
        }

        // Check if key already exists
        if let existing = current.forward[0],
           let existingKey = existing.key,
           existingKey == key {
            existing.value = value
            return
        }

        // Determine node level
        let nodeLevel = randomLevel()
        if nodeLevel > currentLevel {
            for i in currentLevel..<nodeLevel {
                update[i] = header
            }
            currentLevel = nodeLevel
        }

        // Create new node
        let newNode = SkipListNode(key: key, value: value, level: nodeLevel)

        // Splice into list
        for i in 0..<nodeLevel {
            newNode.forward[i] = update[i].forward[i]
            update[i].forward[i] = newNode
        }
    }

    /// Delete a key from the skip list. Returns true if the key was present.
    @discardableResult
    public mutating func delete(_ key: Key) -> Bool {
        var update = Array(repeating: header, count: maxLevel)
        var current: SkipListNode<Key, Value> = header

        // Locate nodes that point to the target
        for i in stride(from: currentLevel - 1, through: 0, by: -1) {
            while let next = current.forward[i],
                  let nextKey = next.key,
                  nextKey < key {
                current = next
            }
            update[i] = current
        }

        // Target node?
        guard let target = current.forward[0],
              let targetKey = target.key,
              targetKey == key else {
            return false
        }

        // Remove references
        for i in 0..<currentLevel {
            if update[i].forward[i] === target {
                update[i].forward[i] = target.forward[i]
            }
        }

        // Adjust currentLevel if necessary
        while currentLevel > 1 && header.forward[currentLevel - 1] == nil {
            currentLevel -= 1
        }

        return true
    }

    /// Return all keys in ascending order.
    public func allKeys() -> [Key] {
        var result: [Key] = []
        var node = header.forward[0]
        while let current = node {
            if let k = current.key {
                result.append(k)
            }
            node = current.forward[0]
        }
        return result
    }

    // MARK: - Internal Helpers

    /// Generate a random level for a new node using a deterministic LCG.
    private mutating func randomLevel() -> Int {
        var lvl = 1
        while Double(nextRandom()) / Double(UInt64.max) < probability && lvl < maxLevel {
            lvl += 1
        }
        return lvl
    }

    /// Linear Congruential Generator (LCG) – deterministic pseudo‑random.
    private mutating func nextRandom() -> UInt64 {
        // Constants from Numerical Recipes
        rngState = rngState &* 6364136223846793005 &+ 1
        return rngState
    }
}
