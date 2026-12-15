import Foundation

nonisolated(unsafe) var _passCount = 0
nonisolated(unsafe) var _failCount = 0
nonisolated(unsafe) var _currentFailed = false
nonisolated(unsafe) var _filter: String? = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : nil

func test(_ name: String, _ body: () throws -> Void) {
    if let f = _filter, !f.split(separator: "|").contains(where: { name.contains($0) }) { return }
    _currentFailed = false
    do { try body() } catch {
        print("  error thrown: \(error)")
        _currentFailed = true
    }
    if _currentFailed { _failCount += 1; print("FAIL \(name)") } else { _passCount += 1 }
}

func expect(_ c: Bool, _ msg: @autoclosure () -> String = "", file: StaticString = #file, line: UInt = #line) {
    if !c {
        _currentFailed = true
        print("  expectation failed \(("\(file)" as NSString).lastPathComponent):\(line) \(msg())")
    }
}

func expectClose(_ a: Double, _ b: Double, tol: Double = 1e-6, _ msg: @autoclosure () -> String = "", file: StaticString = #file, line: UInt = #line) {
    expect(abs(a - b) <= tol, "\(a) !≈ \(b) \(msg())", file: file, line: line)
}

func finishTests() -> Never {
    print("PASS \(_passCount) / FAIL \(_failCount)")
    exit(_failCount == 0 ? 0 : 1)
}
