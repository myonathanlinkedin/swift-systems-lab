struct LSMTree {
    var memtable: [Entry] = []
    let memtableThreshold: Int
    var tables: [SSTable] = []

    init(memtableThreshold: Int = 4) {
        self.memtableThreshold = memtableThreshold
    }

    mutating func insert(key: Point, value: String) {
        let entry = Entry(key: key, value: value)
        memtable.append(entry)
        memtable.sort()
        if memtable.count >= memtableThreshold {
            flush()
        }
    }

    mutating func flush() {
        let newTable = SSTable(entries: memtable)
        tables.append(newTable)
        memtable.removeAll(keepingCapacity: true)
        compactIfNeeded()
    }

    mutating func compactIfNeeded() {
        while tables.count > 2 {
            let table1 = tables.removeFirst()
            let table2 = tables.removeFirst()
            let mergedEntries = mergeSortedEntries(table1.entries, table2.entries)
            let mergedTable = SSTable(entries: mergedEntries)
            tables.insert(mergedTable, at: 0)
        }
    }

    func mergeSortedEntries(_ a: [Entry], _ b: [Entry]) -> [Entry] {
        var result: [Entry] = []
        var i = 0
        var j = 0
        while i < a.count && j < b.count {
            if a[i] < b[j] {
                result.append(a[i]); i += 1
            } else if b[j] < a[i] {
                result.append(b[j]); j += 1
            } else {
                result.append(b[j]); i += 1; j += 1
            }
        }
        while i < a.count { result.append(a[i]); i += 1 }
        while j < b.count { result.append(b[j]); j += 1 }
        return result
    }

    func queryRange(_ box: BoundingBox) -> [String] {
        var result: [String] = []
        for entry in memtable {
            if box.contains(entry.key) {
                result.append(entry.value)
            }
        }
        for table in tables {
            result.append(contentsOf: table.rangeQuery(box))
        }
        return result
    }
}
