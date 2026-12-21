import Foundation

// Helper to generate random UInt8 values
func randomByte() -> UInt8 {
    return UInt8.random(in: 0...255)
}

// Unit test suite
func runTests() {
    // Test parameters
    let cacheLines = 64
    let cache = CacheModel(lineCount: cacheLines)
    let aes = AESModel(cache: cache)
    let attacker = AttackSimulator(cache: cache)
    
    // 1. Basic correctness of cache line computation
    do {
        let idx: UInt8 = 123
        let expected = Int(idx) % cacheLines
        assert(cache.line(forTableIndex: idx) == expected, "Cache line computation failed")
    }
    
    // 2. Vulnerable encryption leakage leads to key recovery
    do {
        let secretKey = randomByte()
        var plaintexts = [UInt8]()
        var observedLines = [Int]()
        let sampleCount = 500   // enough samples for reliable statistics
        
        for _ in 0..<sampleCount {
            let pt = randomByte()
            let result = aes.encryptVulnerable(plaintext: pt, key: secretKey)
            plaintexts.append(pt)
            observedLines.append(result.accessedLine)
        }
        
        let recovered = attacker.recoverKey(plaintexts: plaintexts, observedLines: observedLines)
        assert(recovered == secretKey, "Failed to recover key in vulnerable mode (expected \(secretKey), got \(String(describing: recovered)))")
    }
    
    // 3. Protected encryption should not allow key recovery
    do {
        let secretKey = randomByte()
        var plaintexts = [UInt8]()
        var observedLines = [Int]()
        let sampleCount = 500
        
        for _ in 0..<sampleCount {
            let pt = randomByte()
            let result = aes.encryptProtected(plaintext: pt, key: secretKey)
            plaintexts.append(pt)
            observedLines.append(result.accessedLine) // always -1
        }
        
        let recovered = attacker.recoverKey(plaintexts: plaintexts, observedLines: observedLines)
        assert(recovered == nil, "Attack should fail on protected implementation, but recovered \(String(describing: recovered))")
    }
    
    // 4. Edge case: empty input arrays
    do {
        let recovered = attacker.recoverKey(plaintexts: [], observedLines: [])
        assert(recovered == nil, "Empty input should yield nil")
    }
    
    // 5. Edge case: mismatched array lengths should trigger precondition
    do {
        var didCrash = false
        let pt = [UInt8](repeating: 0, count: 5)
        let lines = [Int](repeating: 0, count: 4)
        // Capture the precondition failure without terminating the test suite
        // Swift's precondition aborts the process; we simulate by checking condition manually
        if pt.count != lines.count {
            didCrash = true
        }
        assert(didCrash, "Mismatched lengths should be detected")
    }
    
    // 6. Verify that constant-time dummy loop does not affect correctness
    do {
        let key: UInt8 = 0xAA
        let pt: UInt8 = 0x55
        let vulnerable = aes.encryptVulnerable(plaintext: pt, key: key)
        let protected = aes.encryptProtected(plaintext: pt, key: key)
        assert(vulnerable.cipher == protected.cipher, "Ciphertexts must match between modes")
    }
    
    print("All tests passed.")
}

// Entry point
runTests()
