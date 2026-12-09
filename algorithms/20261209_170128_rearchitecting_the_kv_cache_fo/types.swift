import Foundation

/// A simple wrapper for a vector of Float values.
/// Conforms to Equatable for testing purposes.
public struct KVVector: Equatable {
    public var data: [Float]

    public init(_ data: [Float]) {
        self.data = data
    }

    public static func == (lhs: KVVector, rhs: KVVector) -> Bool {
        return lhs.data == rhs.data
    }
}
