import Foundation
import Testing
@testable import lily

struct SequenceHexTests {
    @Test func bytesReadAsTwoLowerCaseDigitsEach() {
        #expect(Data([0x00, 0x0f, 0xa0, 0xff]).hexString == "000fa0ff")
        #expect([UInt8]().hexString.isEmpty)
    }
}
