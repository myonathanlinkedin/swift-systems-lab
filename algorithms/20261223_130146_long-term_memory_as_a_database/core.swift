import Foundation

// Simple key-value pair that is comparable by key, then by value for deterministic ordering.
public struct KeyValue: Comparable, Equatable {
    public let key: String
    public let value: String

    public init(key: String, value: String) {
        self.key = key
        self.value = value
    }

    // Comparable: order by key, then by value.
    public static func < (lhs: KeyValue, rhs: KeyValue) -> Bool {
        if lhs.key != rhs.key {
            return lhs.key < rhs.key
        }
        return lhs.value < rhs.value
    }

    public static func == (lhs: KeyValue, rhs: KeyValue) -> Bool {
        return lhs.key == rhs.key && lhs.value == rhs.value
    }
}

// Immutable Sorted String Table (SSTable) used as on‑disk component (simulated in‑memory).
public struct SSTable {
    // Sorted array of key‑value pairs.
    public let entries: [KeyValue]

    // Build an SSTable from an unsorted dictionary; entries are sorted by key.
    public init(from dict: [String: String]) {
        var temp: [KeyValue] = []
        temp.reserveCapacity(dict.count)
        for (k, v) in dict {
            temp.append(KeyValue(key: k, value: v))
        }
        // Stable sort to guarantee deterministic order.
        self.entries = temp.sorted()
    }

    // Binary search for a key; returns associated value if present.
    public func get(_ key: String) -> String? {
        var low = 0
        var high = entries.count - 1
        while low <= high {
            let mid = (low + high) / 2
            let midKey = entries[mid].key
            if midKey == key {
                return entries[mid].value
            } else if midKey < key {
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return nil
    }

    // Return all entries whose keys lie in [start, end] inclusive, in sorted order.
    public func range(start: String, end: String) -> [(String, String)] {
        guard !entries.isEmpty else { return [] }
        // Find first index >= start.
        var left = 0
        var right = entries.count
        while left < right {
            let mid = (left + right) / 2
            if entries[mid].key < start {
                left = mid + 1
            } else {
                right = mid
            }
        }
        var result: [(String, String)] = []
        var idx = left
        while idx < entries.count && entries[idx].key <= end {
            let kv = entries[idx]
            result.append((kv.key, kv.value))
            idx += 1
        }
        return result
    }

    // Merge two sorted SSTables into a new sorted SSTable.
    public static func merge(_ a: SSTable, _ b: SSTable) -> SSTable {
        var merged: [KeyValue] = []
        merged.reserveCapacity(a.entries.count + b.entries.count)
        var i = 0
        var j = 0
        while i < a.entries.count && j < b.entries.count {
            let lhs = a.entries[i]
            let rhs = b.entries[j]
            if lhs.key == rhs.key {
                // Keep the newer value from `b` (assumed later flush).
                merged.append(rhs)
                i += 1
                j += 1
            } else if lhs < rhs {
                merged.append(lhs)
                i += 1
            } else {
                merged.append(rhs)
                j += 1
            }
        }
        while i < a.entries.count {
            merged.append(a.entries[i])
            i += 1
        }
        while j < b.entries.count {
            merged.append(b.entries[j])
            j += 1
        }
        // Remove possible duplicate keys that could arise from multiple merges.
        var deduped: [KeyValue] = []
        var lastKey: String? = nil
        for kv in merged {
            if kv.key != lastKey {
                deduped.append(kv)
                lastKey = kv.key
            } else {
                // Overwrite with later occurrence (rightmost in merged order).
                deduped[deduped.count - 1] = kv
            }
        }
        return SSTable(entries: deduped)
    }

    // Private initializer used by merge to avoid re‑sorting.
    private init(entries: [KeyValue]) {
        self.entries = entries
    }
}

// Log‑Structured Merge Tree (LSM) with a single mutable memtable and a list of immutable SSTables.
public struct LSMTree {
    // In‑memory write buffer.
    var memTable: [String: String] = [:]
    // Immutable on‑disk components, newest first.
    var sstables: [SSTable] = []

    // Threshold at which the memtable is flushed to a new SSTable.
    public let memTableThreshold: Int

    public init(memTableThreshold: Int = 4) {
        self.memTableThreshold = max(1, memTableThreshold)
    }

    // Insert or update a key‑value pair.
    public mutating func put(key: String, value: String) {
        memTable[key] = value
        if memTable.count >= memTableThreshold {
            flush()
        }
    }

    // Retrieve a value for a given key, searching memtable first then SSTables.
    public func get(_ key: String) -> String? {
        if let v = memTable[key] {
            return v
        }
        for sstable in sstables {
            if let v = sstable.get(key) {
                return v
            }
        }
        return nil
    }

    // Range query inclusive of start and end keys.
    public func range(start: String, end: String) -> [(String, String)] {
        var resultDict: [String: String] = [:]

        // Collect from memtable.
        for (k, v) in memTable where k >= start && k <= end {
            resultDict[k] = v
        }

        // Collect from each SSTable (newer tables overwrite older ones).
        for sstable in sstables {
            let pairs = sstable.range(start: start, end: end)
            for (k, v) in pairs {
                resultDict[k] = v
            }
        }

        // Return sorted by key.
        let sortedKeys = resultDict.keys.sorted()
        return sortedKeys.map { ($0, resultDict[$0]!) }
    }

    // Explicitly flush the current memtable to a new SSTable.
    public mutating func flush() {
        guard !memTable.isEmpty else { return }
        let newSSTable = SSTable(from: memTable)
        sstables.insert(newSSTable, at: 0) // newest first
        memTable.removeAll(keepingCapacity: true)
        // Optional: trigger compaction when more than a small number of SSTables exist.
        if sstables.count > 2 {
            compact()
        }
    }

    // Merge all existing SSTables into a single SSTable to bound read amplification.
    public mutating func compact() {
        guard sstables.count > 1 else { return }
        var merged = sstables.removeLast()
        while let next = sstables.popLast() {
            merged = SSTable.merge(next, merged)
        }
        sstables = [merged]
    }

    // For testing: expose internal state (read‑only).
    public func currentMemTableCount() -> Int {
        return memTable.count
    }

    public func sstableCount() -> Int {
        return sstables.count
    }
}
