import Foundation

public struct Entry {
    public let key: String
    public var value: Data
    public var tombstone: Bool
}

public struct Zone: Comparable {
    public var id: Int
    public var entries: [Entry]
    public var capacity: Int

    public var usedBytes: Int {
        var sum = 0
        for e in entries where !e.tombstone {
            sum += e.key.utf8.count + e.value.count
        }
        return sum
    }

    public var wasteBytes: Int {
        return capacity - usedBytes
    }

    public init(id: Int, capacity: Int) {
        self.id = id
        self.capacity = capacity
        self.entries = []
    }

    public mutating func append(_ entry: Entry) -> Bool {
        let entrySize = entry.key.utf8.count + entry.value.count
        if usedBytes + entrySize > capacity {
            return false
        }
        entries.append(entry)
        return true
    }

    // Comparable based on waste (more waste = greater)
    public static func < (lhs: Zone, rhs: Zone) -> Bool {
        return lhs.wasteBytes < rhs.wasteBytes
    }

    public static func == (lhs: Zone, rhs: Zone) -> Bool {
        return lhs.id == rhs.id &&
               lhs.capacity == rhs.capacity &&
               lhs.entries.count == rhs.entries.count
    }
}

public final class ZonesDB {
    var zones: [Zone] = []
    var nextZoneId: Int = 0
    var index: [String: (zoneId: Int, entryIdx: Int)] = [:]
    let zoneCapacity: Int
    let maxZonesBeforeMerge: Int

    public init(zoneCapacity: Int = 1024, maxZonesBeforeMerge: Int = 4) {
        self.zoneCapacity = zoneCapacity
        self.maxZonesBeforeMerge = maxZonesBeforeMerge
        allocateNewZone()
    }

    func allocateNewZone() {
        let zone = Zone(id: nextZoneId, capacity: zoneCapacity)
        zones.append(zone)
        nextZoneId += 1
    }

    func zoneIndex(for id: Int) -> Int? {
        for (i, z) in zones.enumerated() where z.id == id {
            return i
        }
        return nil
    }

    public func put(key: String, value: Data) {
        // Tombstone previous entry if it exists
        if let old = index[key],
           let oldZoneIdx = zoneIndex(for: old.zoneId) {
            zones[oldZoneIdx].entries[old.entryIdx].tombstone = true
        }

        let entry = Entry(key: key, value: value, tombstone: false)
        var appended = false

        // Try to append to the last zone
        if var last = zones.last {
            appended = last.append(entry)
            if appended {
                zones[zones.count - 1] = last
            }
        }

        // If it didn't fit, allocate a fresh zone
        if !appended {
            allocateNewZone()
            var fresh = zones.last!
            let ok = fresh.append(entry)
            precondition(ok, "Entry larger than zone capacity")
            zones[zones.count - 1] = fresh
        }

        // Record location of the new entry
        let lastIdx = zones.count - 1
        let zoneId = zones[lastIdx].id
        let entryIdx = zones[lastIdx].entries.count - 1
        index[key] = (zoneId: zoneId, entryIdx: entryIdx)

        // Merge if we have too many zones
        if zones.count > maxZonesBeforeMerge {
            mergeMostWastefulZones()
        }
    }

    public func get(key: String) -> Data? {
        guard let loc = index[key],
              let zi = zoneIndex(for: loc.zoneId) else { return nil }
        let entry = zones[zi].entries[loc.entryIdx]
        return entry.tombstone ? nil : entry.value
    }

    public func delete(key: String) {
        guard let loc = index[key],
              let zi = zoneIndex(for: loc.zoneId) else { return }
        zones[zi].entries[loc.entryIdx].tombstone = true
        index.removeValue(forKey: key)

        if zones.count > maxZonesBeforeMerge {
            mergeMostWastefulZones()
        }
    }

    // Merge the two zones with the greatest waste
    func mergeMostWastefulZones() {
        guard zones.count >= 2 else { return }
        let sorted = zones.sorted(by: >)          // descending waste
        let zoneA = sorted[0]
        let zoneB = sorted[1]

        var merged = Zone(id: nextZoneId, capacity: zoneCapacity * 2)
        nextZoneId += 1

        func copyLive(from zone: Zone) {
            for entry in zone.entries where !entry.tombstone {
                _ = merged.append(entry)          // merged capacity is ample
            }
        }

        copyLive(from: zoneA)
        copyLive(from: zoneB)

        zones.removeAll { $0.id == zoneA.id || $0.id == zoneB.id }
        zones.append(merged)
        rebuildIndex()
    }

    func rebuildIndex() {
        index.removeAll()
        for zone in zones {
            for (idx, entry) in zone.entries.enumerated() where !entry.tombstone {
                index[entry.key] = (zoneId: zone.id, entryIdx: idx)
            }
        }
    }

    // Helpers for testing
    public func zoneCount() -> Int { zones.count }
    public func totalWaste() -> Int { zones.reduce(0) { $0 + $1.wasteBytes } }
}
