import Foundation

/// A generic protocol for search algorithms over a collection.
public protocol SearchAlgorithm {
    associatedtype Element
    /// Searches for `target` in a sorted `array`.
    /// - Returns: The index of `target` if found, otherwise `nil`.
    func search(_ array: [Element], for target: Element) -> Int?
}
