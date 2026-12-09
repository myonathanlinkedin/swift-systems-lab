import Foundation

/// KVCache stores key and value vectors for multiple transformer layers.
/// It behaves as a fixed‑size circular buffer per layer, overwriting the oldest
/// entries when capacity is exceeded.
///
/// - Parameters:
///   - numLayers: Number of transformer layers the cache supports.
///   - capacity: Maximum number of KV pairs stored per layer (i.e., the
///               context window that can be cached).
public struct KVCache {
    public let numLayers: Int
    public let capacity: Int

    // Stored as [layer][position] -> vector data
    public var keys: [[[Float]]]
    public var values: [[[Float]]]

    // Write cursor for the circular buffer (shared across layers)
    var writePos: Int = 0
    // Number of valid entries currently in the buffer (≤ capacity)
    var count: Int = 0

    /// Creates an empty KVCache.
    /// All vectors are initially empty; they will be replaced on `append`.
    public init(numLayers: Int, capacity: Int) {
        precondition(numLayers > 0, "numLayers must be positive")
        precondition(capacity > 0, "capacity must be positive")
        self.numLayers = numLayers
        self.capacity = capacity

        // Allocate a 2‑D array per layer, each slot initially empty.
        let emptyLayer = Array(repeating: [Float](), count: capacity)
        self.keys = Array(repeating: emptyLayer, count: numLayers)
        self.values = Array(repeating: emptyLayer, count: numLayers)
    }

    /// Appends a new key/value pair for a specific layer.
    /// If the buffer is full, the oldest entry is overwritten.
    ///
    /// - Parameters:
    ///   - layer: Layer index (0‑based).
    ///   - key:   Key vector.
    ///   - value: Value vector.
    public mutating func append(layer: Int, key: [Float], value: [Float]) {
        precondition(layer >= 0 && layer < numLayers, "layer out of range")
        // Store at current write position.
        keys[layer][writePos] = key
        values[layer][writePos] = value

        // Advance cursor.
        writePos = (writePos + 1) % capacity
        if count < capacity {
            count += 1
        }
    }

    /// Retrieves a contiguous slice of key/value vectors for a given layer.
    ///
    /// - Parameters:
    ///   - layer:  Layer index (0‑based).
    ///   - start:  Zero‑based offset from the *oldest* stored entry.
    ///   - length: Number of entries to return.
    /// - Returns: Tuple containing arrays of key vectors and value vectors.
    public func retrieve(layer: Int, start: Int, length: Int) -> (keys: [[Float]], values: [[Float]]) {
        precondition(layer >= 0 && layer < numLayers, "layer out of range")
        precondition(start >= 0 && length >= 0, "start/length must be non‑negative")
        precondition(start + length <= count, "requested slice exceeds stored entries")

        var resultKeys: [[Float]] = []
        var resultValues: [[Float]] = []

        // Compute the absolute index of the first requested element.
        // The oldest element resides at (writePos - count) modulo capacity.
        let oldestPos = (writePos - count + capacity) % capacity
        var idx = (oldestPos + start) % capacity

        for _ in 0..<length {
            resultKeys.append(keys[layer][idx])
            resultValues.append(values[layer][idx])
            idx = (idx + 1) % capacity
        }

        return (resultKeys, resultValues)
    }

    /// Returns the number of valid entries currently stored (≤ capacity).
    public func storedCount() -> Int {
        return count
    }
}
