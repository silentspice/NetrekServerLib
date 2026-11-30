import Foundation
@testable import NetrekServerLib

class MockPlayerTransport: PlayerTransport {
    var sentData: [Data] = []
    var flushCount = 0
    var disconnectCount = 0

    func send(_ data: Data) {
        sentData.append(data)
    }
    func flush() {
        flushCount += 1
    }
    func disconnect() {
        disconnectCount += 1
    }
}
