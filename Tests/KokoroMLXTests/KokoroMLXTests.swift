import XCTest
@testable import KokoroMLX

final class KokoroMLXTests: XCTestCase {
    /// Smoke test: the vendored module links and the core public type is reachable.
    /// (Inference is exercised through the wrapper's engine-admission tests.)
    func testModuleLinks() throws {
        _ = KokoroModel.self
    }
}
