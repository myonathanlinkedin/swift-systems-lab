public struct EncryptedWeight: Comparable, Hashable {
    private static var secretKey: Int { 0x9ABCDEF }
    var cipher: Int

    public init(_ plain: Int) {
        self.cipher = plain + EncryptedWeight.secretKey
    }

    public func reveal() -> Int {
        return cipher - EncryptedWeight.secretKey
    }

    public static func +(lhs: EncryptedWeight, rhs: EncryptedWeight) -> EncryptedWeight {
        let sum = lhs.reveal() + rhs.reveal()
        return EncryptedWeight(sum)
    }

    public static func < (lhs: EncryptedWeight, rhs: EncryptedWeight) -> Bool {
        return lhs.reveal() < rhs.reveal()
    }

    public static func == (lhs: EncryptedWeight, rhs: EncryptedWeight) -> Bool {
        return lhs.reveal() == rhs.reveal()
    }

    public static var infinity: EncryptedWeight {
        // A sufficiently large value that will not overflow during addition in typical test graphs
        return EncryptedWeight(Int.max / 4)
    }
}

public struct Edge {
    public let target: Int
    public let weight: EncryptedWeight

    public init(target: Int, weight: EncryptedWeight) {
        self.target = target
        self.weight = weight
    }
}

public struct Graph {
    public let vertexCount: Int
    public var adjacency: [[Edge]]

    public init(vertexCount: Int) {
        self.vertexCount = vertexCount
        self.adjacency = Array(repeating: [], count: vertexCount)
    }

    public mutating func addEdge(from: Int, to: Int, weight: Int) {
        let enc = EncryptedWeight(weight)
        adjacency[from].append(Edge(target: to, weight: enc))
    }

    public func allEdges() -> [(source: Int, edge: Edge)] {
        var result: [(Int, Edge)] = []
        for (src, edges) in adjacency.enumerated() {
            for e in edges {
                result.append((src, e))
            }
        }
        return result
    }
}
