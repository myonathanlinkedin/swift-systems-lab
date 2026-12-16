import Foundation

public struct Graph {
    public var adjacency: [[Bool]]

    public init(_ adjacency: [[Bool]]) {
        let n = adjacency.count
        for row in adjacency {
            precondition(row.count == n, "Adjacency matrix must be square")
        }
        self.adjacency = adjacency
    }

    public var vertexCount: Int {
        adjacency.count
    }

    public func isUndirected() -> Bool {
        let n = vertexCount
        for i in 0..<n {
            if adjacency[i][i] { return false }
            for j in i+1..<n {
                if adjacency[i][j] != adjacency[j][i] { return false }
            }
        }
        return true
    }

    public func degree(of v: Int) -> Int {
        adjacency[v].filter { $0 }.count
    }

    public func degreeSequence() -> [Int] {
        (0..<vertexCount).map { degree(of: $0) }.sorted()
    }

    public func isRegular() -> Bool {
        guard vertexCount > 0 else { return true }
        let d = degree(of: 0)
        for v in 1..<vertexCount {
            if degree(of: v) != d { return false }
        }
        return true
    }

    public func parametersIfStronglyRegular() -> (k: Int, lambda: Int, mu: Int)? {
        guard isUndirected(), isRegular() else { return nil }
        let n = vertexCount
        let k = degree(of: 0)
        var lambda: Int? = nil
        var mu: Int? = nil

        for i in 0..<n {
            for j in i+1..<n {
                var common = 0
                for w in 0..<n {
                    if adjacency[i][w] && adjacency[w][j] {
                        common += 1
                    }
                }
                if adjacency[i][j] {
                    if lambda == nil {
                        lambda = common
                    } else if lambda! != common {
                        return nil
                    }
                } else {
                    if mu == nil {
                        mu = common
                    } else if mu! != common {
                        return nil
                    }
                }
            }
        }
        guard let lam = lambda, let mu = mu else { return nil }
        return (k, lam, mu)
    }

    public func isStronglyRegular() -> Bool {
        parametersIfStronglyRegular() != nil
    }

    public func complement() -> Graph {
        let n = vertexCount
        var comp = [[Bool]](repeating: [Bool](repeating: false, count: n), count: n)
        for i in 0..<n {
            for j in 0..<n where i != j {
                comp[i][j] = !adjacency[i][j]
            }
        }
        return Graph(comp)
    }

    public func automorphismCount() -> Int {
        let n = vertexCount
        var used = [Bool](repeating: false, count: n)
        var perm = [Int](repeating: 0, count: n)
        var count = 0

        func backtrack(_ idx: Int) {
            if idx == n {
                var ok = true
                outer: for i in 0..<n {
                    for j in 0..<n {
                        if adjacency[i][j] != adjacency[perm[i]][perm[j]] {
                            ok = false
                            break outer
                        }
                    }
                }
                if ok { count += 1 }
                return
            }
            for v in 0..<n where !used[v] {
                used[v] = true
                perm[idx] = v
                backtrack(idx + 1)
                used[v] = false
            }
        }

        backtrack(0)
        return count
    }

    public static func areIsomorphic(_ g1: Graph, _ g2: Graph) -> Bool {
        guard g1.vertexCount == g2.vertexCount else { return false }
        let n = g1.vertexCount
        if g1.degreeSequence() != g2.degreeSequence() { return false }

        var used = [Bool](repeating: false, count: n)
        var perm = [Int](repeating: 0, count: n)
        var found = false

        func backtrack(_ idx: Int) {
            if found { return }
            if idx == n {
                var ok = true
                outer: for i in 0..<n {
                    for j in 0..<n {
                        if g1.adjacency[i][j] != g2.adjacency[perm[i]][perm[j]] {
                            ok = false
                            break outer
                        }
                    }
                }
                if ok { found = true }
                return
            }
            let targetDeg = g1.degree(of: idx)
            for v in 0..<n where !used[v] && g2.degree(of: v) == targetDeg {
                used[v] = true
                perm[idx] = v
                backtrack(idx + 1)
                used[v] = false
            }
        }

        backtrack(0)
        return found
    }

    // MARK: - Known Strongly Regular Graphs

    public static func petersen() -> Graph {
        // 10 vertices, degree 3, λ = 0, μ = 1
        let n = 10
        var adj = [[Bool]](repeating: [Bool](repeating: false, count: n), count: n)

        // outer 5-cycle
        for i in 0..<5 {
            let a = i
            let b = (i + 1) % 5
            adj[a][b] = true
            adj[b][a] = true
        }

        // inner 5-cycle (shifted)
        for i in 0..<5 {
            let a = i + 5
            let b = ((i + 2) % 5) + 5
            adj[a][b] = true
            adj[b][a] = true
        }

        // spokes
        for i in 0..<5 {
            let a = i
            let b = i + 5
            adj[a][b] = true
            adj[b][a] = true
        }

        return Graph(adj)
    }

    public static func paley9() -> Graph {
        // Paley graph of order 9 (quadratic residues modulo 9)
        // Vertices 0..8, edge between i and j iff (i - j) is a quadratic residue mod 9
        let n = 9
        var adj = [[Bool]](repeating: [Bool](repeating: false, count: n), count: n)
        let residues: Set<Int> = [1, 4, 7] // squares mod 9 (excluding 0)
        for i in 0..<n {
            for j in i+1..<n {
                let diff = (i - j + n) % n
                if residues.contains(diff) {
                    adj[i][j] = true
                    adj[j][i] = true
                }
            }
        }
        return Graph(adj)
    }
}
