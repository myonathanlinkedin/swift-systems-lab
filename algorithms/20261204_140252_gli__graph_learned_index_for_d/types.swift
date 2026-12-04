import Foundation

/// Unique identifier for a node in the graph.
public typealias NodeID = Int

/// Represents a simple linear regression model: y = slope * x + intercept
public struct LinearModel {
    public var slope: Double
    public var intercept: Double

    public init(slope: Double = 0.0, intercept: Double = 0.0) {
        self.slope = slope
        self.intercept = intercept
    }

    /// Predicts y for a given x.
    @inline(__always)
    public func predict(x: Double) -> Double {
        return slope * x + intercept
    }

    /// Fits a linear model to the given (x, y) points using ordinary least squares.
    /// - Parameters:
    ///   - xs: Independent variable values.
    ///   - ys: Dependent variable values.
    /// - Returns: Fitted LinearModel. If variance of xs is zero, returns slope 0 and intercept = mean(y).
    public static func fit(xs: [Double], ys: [Double]) -> LinearModel {
        precondition(xs.count == ys.count && !xs.isEmpty, "Arrays must be non‑empty and of equal length")
        let n = Double(xs.count)

        var sumX = 0.0, sumY = 0.0, sumXX = 0.0, sumXY = 0.0
        for i in 0..<xs.count {
            let x = xs[i]
            let y = ys[i]
            sumX += x
            sumY += y
            sumXX += x * x
            sumXY += x * y
        }

        let denominator = n * sumXX - sumX * sumX
        if abs(denominator) < 1e-12 {
            // All xs are identical; fallback to horizontal line at mean(y)
            let meanY = sumY / n
            return LinearModel(slope: 0.0, intercept: meanY)
        }

        let slope = (n * sumXY - sumX * sumY) / denominator
        let intercept = (sumY - slope * sumX) / n
        return LinearModel(slope: slope, intercept: intercept)
    }
}

/// Index entry for a node's adjacency list.
public struct NodeIndex {
    public var model: LinearModel
    public var count: Int          // Number of neighbors
    public var minNeighbor: Int    // Smallest neighbor ID (sorted list)
    public var maxNeighbor: Int    // Largest neighbor ID (sorted list)

    public init(model: LinearModel, count: Int, minNeighbor: Int, maxNeighbor: Int) {
        self.model = model
        self.count = count
        self.minNeighbor = minNeighbor
        self.maxNeighbor = maxNeighbor
    }
}
