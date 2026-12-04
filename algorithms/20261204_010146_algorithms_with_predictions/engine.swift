import Foundation

/// Interpolation Search implementation for integer arrays.
/// Works efficiently on uniformly distributed sorted data.
public struct InterpolationSearch<Element: BinaryInteger>: SearchAlgorithm {
    
    /// Performs interpolation search on a sorted array of integers.
    /// - Parameters:
    ///   - array: Sorted array of integers (ascending order).
    ///   - target: The integer value to locate.
    /// - Returns: Index of `target` if present; otherwise `nil`.
    public func search(_ array: [Element], for target: Element) -> Int? {
        // Edge cases: empty array or single-element array.
        guard !array.isEmpty else { return nil }
        if array.count == 1 {
            return array[0] == target ? 0 : nil
        }
        
        var low = 0
        var high = array.count - 1
        
        // Ensure target lies within the current search bounds.
        while low <= high,
              target >= array[low],
              target <= array[high] {
            
            // If the values at low and high are equal, we cannot interpolate.
            // Fall back to linear check at the boundaries.
            if array[low] == array[high] {
                if array[low] == target {
                    return low
                } else {
                    break
                }
            }
            
            // Compute the probe position using 64‑bit arithmetic to avoid overflow.
            let lowVal = Int64(array[low])
            let highVal = Int64(array[high])
            let targetVal = Int64(target)
            let pos = low + Int(
                ((targetVal - lowVal) * Int64(high - low)) /
                (highVal - lowVal)
            )
            
            // Guard against out‑of‑range positions due to integer division rounding.
            if pos < low || pos > high {
                break
            }
            
            let valueAtPos = array[pos]
            if valueAtPos == target {
                return pos
            } else if valueAtPos < target {
                low = pos + 1
            } else {
                high = pos - 1
            }
        }
        return nil
    }
}
