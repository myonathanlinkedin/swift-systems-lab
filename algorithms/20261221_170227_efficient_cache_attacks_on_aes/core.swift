import Foundation

// Simple static AES S-Box (identity for simplicity, can be any permutation)
public struct SBox {
    public static let table: [UInt8] = {
        var arr = [UInt8](repeating: 0, count: 256)
        for i in 0..<256 {
            arr[i] = UInt8(i) // identity mapping; replace with real S-Box if desired
        }
        return arr
    }()
}

// Model of a direct-mapped cache for the S-Box lookups
public struct CacheModel {
    public let lineCount: Int
    
    public init(lineCount: Int = 64) {
        precondition(lineCount > 0, "Cache must have at least one line")
        self.lineCount = lineCount
    }
    
    // Returns the cache line index for a given table index
    @inline(__always)
    public func line(forTableIndex index: UInt8) -> Int {
        return Int(index) % lineCount
    }
}

// AES encryption simulation (single-byte round) with two modes
public struct AESModel {
    public let cache: CacheModel
    
    public init(cache: CacheModel = CacheModel()) {
        self.cache = cache
    }
    
    // Vulnerable encryption: accesses only the needed S-Box entry
    // Returns ciphertext and the cache line that was accessed
    public func encryptVulnerable(plaintext: UInt8, key: UInt8) -> (cipher: UInt8, accessedLine: Int) {
        let index = plaintext ^ key
        let line = cache.line(forTableIndex: index)
        let cipher = SBox.table[Int(index)]
        return (cipher, line)
    }
    
    // Protected encryption: accesses all S-Box entries (constant-time)
    // The observed line is deliberately set to -1 to indicate no useful leakage
    public func encryptProtected(plaintext: UInt8, key: UInt8) -> (cipher: UInt8, accessedLine: Int) {
        // Simulate constant-time by iterating over the whole table
        var dummy: UInt8 = 0
        for i in 0..<256 {
            // Perform a dummy operation to prevent compiler optimizations
            dummy ^= SBox.table[i] &* UInt8(i)
        }
        // Real encryption still uses the correct index for correctness
        let index = plaintext ^ key
        let cipher = SBox.table[Int(index)]
        // No cache line leakage
        return (cipher, -1)
    }
}

// Attack simulator that attempts to recover the secret key from observed cache lines
public struct AttackSimulator {
    public let cache: CacheModel
    
    public init(cache: CacheModel = CacheModel()) {
        self.cache = cache
    }
    
    // Recover key using simple frequency analysis.
    // Returns the most likely key if it is unique, otherwise nil.
    public func recoverKey(plaintexts: [UInt8], observedLines: [Int]) -> UInt8? {
        precondition(plaintexts.count == observedLines.count, "Mismatched input lengths")
        guard !plaintexts.isEmpty else { return nil }
        
        var score = [UInt16](repeating: 0, count: 256) // count matches per guess
        
        for (p, line) in zip(plaintexts, observedLines) {
            // If line == -1, the attack provides no information for this sample
            guard line >= 0 else { continue }
            for guess in 0..<256 {
                let predictedLine = cache.line(forTableIndex: p ^ UInt8(guess))
                if predictedLine == line {
                    score[guess] &+= 1
                }
            }
        }
        
        // Find the maximum score
        guard let maxScore = score.max() else { return nil }
        // Determine how many guesses achieve this max
        let candidates = score.enumerated().filter { $0.element == maxScore }.map { UInt8($0.offset) }
        return candidates.count == 1 ? candidates.first : nil
    }
}
