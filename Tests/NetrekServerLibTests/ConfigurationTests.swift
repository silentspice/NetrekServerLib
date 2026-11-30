import XCTest
@testable import NetrekServerLib

final class ConfigurationTests: XCTestCase {

    func testDefaultConfiguration() {
        let config = ServerConfiguration()
        XCTAssertEqual(config.gameStyle, .empire)
        XCTAssertNil(config.domainName)
        XCTAssertFalse(config.debug)
        XCTAssertTrue(config.directory.contains("netrek"))
    }

    func testCustomConfiguration() {
        let config = ServerConfiguration(
            gameStyle: .bronco,
            directory: "/tmp/test-netrek",
            domainName: "test.netrek.org",
            debug: true
        )
        XCTAssertEqual(config.gameStyle, .bronco)
        XCTAssertEqual(config.directory, "/tmp/test-netrek")
        XCTAssertEqual(config.domainName, "test.netrek.org")
        XCTAssertTrue(config.debug)
    }

    func testGameStyleCases() {
        XCTAssertEqual(GameStyle.allCases.count, 2)
        XCTAssertTrue(GameStyle.allCases.contains(.bronco))
        XCTAssertTrue(GameStyle.allCases.contains(.empire))
    }

    func testGameStyleRawValues() {
        XCTAssertEqual(GameStyle.bronco.rawValue, "bronco")
        XCTAssertEqual(GameStyle.empire.rawValue, "empire")
    }
}
