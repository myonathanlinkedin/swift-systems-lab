import Foundation

enum Precision {
    case high
    case low
}

struct CacheEntry {
    var value: Any
    var precision: Precision
    var lastAccess: Int
}

struct MixedPrecisionKVCache<Key: Hashable> {
    let capacity: Int
    var entries: [Key: CacheEntry] = [:]
    var recencyList: [Key] = []
    var accessCounter: Int = 0

    init(capacity: Int) {
        precondition(capacity > 0, "Capacity must be positive")
        self.capacity = capacity
    }

    mutating func set(key: Key, value: Double) {
        setInternal(key: key, value: value, precision: .high)
    }

    mutating func set(key: Key, value: Float) {
        setInternal(key: key, value: value, precision: .low)
    }

    private mutating func setInternal(key: Key, value: Any, precision: Precision) {
        accessCounter += 1
        if let _ = entries[key] {
            var entry = entries[key]!
            entry.value = value
            entry.precision = precision
            entry.lastAccess = accessCounter
            entries[key] = entry
            if let index = recencyList.firstIndex(of: key) {
                recencyList.remove(at: index)
                recencyList.append(key)
            }
        } else {
            if entries.count >= capacity {
                evict()
            }
            let entry = CacheEntry(value: value, precision: precision, lastAccess: accessCounter)
            entries[key] = entry
            recencyList.append(key)
        }
    }

    mutating func get(key: Key) -> Any? {
        accessCounter += 1
        guard var entry = entries[key] else { return nil }
        entry.lastAccess = accessCounter
        entries[key] = entry
        if let index = recencyList.firstIndex(of: key) {
            recencyList.remove(at: index)
            recencyList.append(key)
        }
        return entry.value
    }

    mutating func promote(key: Key) {
        guard var entry = entries[key] else { return }
        if entry.precision == .low {
            if let floatVal = entry.value as? Float {
                entry.value = Double(floatVal)
                entry.precision = .high
                entries[key] = entry
            }
        }
    }

    mutating func demote(key: Key) {
        guard var entry = entries[key] else { return }
        if entry.precision == .high {
            if let doubleVal = entry.value as? Double {
                entry.value = Float(doubleVal)
                entry.precision = .low
                entries[key] = entry
            }
        }
    }

    private mutating func evict() {
        guard let lruKey = recencyList.first else { return }
        entries.removeValue(forKey: lruKey)
        recencyList.removeFirst()
    }

    // Exposed for testing
    func currentKeys() -> [Key] {
        return recencyList
    }

    func entryPrecision(for key: Key) -> Precision? {
        return entries[key]?.precision
    }
}
