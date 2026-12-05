import Foundation

// MinCostFlow implements the successive shortest augmenting path algorithm
// with potentials to compute a minimum-cost flow of a specified value.
struct MinCostFlow {
    var graph: Graph

    init(graph: Graph) {
        self.graph = graph
    }

    // Computes the maximum flow up to `maxf` from source `s` to sink `t`.
    // Returns a tuple containing the achieved flow and its total cost.
    mutating func minCostFlow(_ s: Int, _ t: Int, _ maxf: Int) -> (flow: Int, cost: Int) {
        var flow = 0
        var cost = 0
        var potential = Array(repeating: 0, count: graph.n)

        while flow < maxf {
            var dist = Array(repeating: Int.max / 4, count: graph.n)
            var prevv = Array(repeating: -1, count: graph.n)
            var preve = Array(repeating: -1, count: graph.n)
            dist[s] = 0
            var pq = PriorityQueue<(Int, Int)>(sort: { $0.0 < $1.0 })
            pq.push((0, s))

            while let (d, v) = pq.pop() {
                if dist[v] < d { continue }
                for (i, e) in graph.adj[v].enumerated() {
                    if e.capacity > 0 {
                        let nd = d + e.cost + potential[v] - potential[e.to]
                        if dist[e.to] > nd {
                            dist[e.to] = nd
                            prevv[e.to] = v
                            preve[e.to] = i
                            pq.push((nd, e.to))
                        }
                    }
                }
            }

            if dist[t] == Int.max / 4 { break } // No more augmenting path

            for v in 0..<graph.n {
                if dist[v] < Int.max / 4 {
                    potential[v] += dist[v]
                }
            }

            var addf = maxf - flow
            var v = t
            while v != s {
                let e = graph.adj[prevv[v]][preve[v]]
                if addf > e.capacity { addf = e.capacity }
                v = prevv[v]
            }

            v = t
            while v != s {
                var e = graph.adj[prevv[v]][preve[v]]
                e.capacity -= addf
                graph.adj[prevv[v]][preve[v]] = e
                var rev = graph.adj[v][e.rev]
                rev.capacity += addf
                graph.adj[v][e.rev] = rev
                v = prevv[v]
            }

            flow += addf
            cost += addf * potential[t]
        }

        return (flow, cost)
    }
}
