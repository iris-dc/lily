import Foundation
import Testing
@testable import lily

/// The app's reading of a typed text against Laurel's own classes. The three tables were printed by
/// `org.iris.laurel.util.Texts` and `TextFolding` themselves, asked one code point at a time on Java 21
/// (Unicode 15.0): where a text of that one code point is stripped to nothing, shows nothing, or breaks its line.
/// Every scalar is asked here and compared. The program is kept beside the review's logs (`TextOracle.java`).
struct TextRulesOracleTests {
    private static let padding = """
        0-20 7F-A0 AD 600-605 61C 6DD 70F 890-891 8E2 115F-1160 1680 180E 2000-200F 2028-202F 205F-2064
        2066-206F 2800 3000 3164 FEFF FFA0 FFF9-FFFB
        """
    private static let breaksItsLine = "0-1F 7F-9F 2028-202E 2066-2069"
    private static let showsNothing = """
        0-20 7F-A0 AD 300-36F 483-489 591-5BD 5BF 5C1-5C2 5C4-5C5 5C7 600-605 610-61A 61C 64B-65F 670
        6D6-6DD 6DF-6E4 6E7-6E8 6EA-6ED 70F 711 730-74A 7A6-7B0 7EB-7F3 7FD 816-819 81B-823 825-827 829-82D
        859-85B 890-891 898-89F 8CA-902 93A 93C 941-948 94D 951-957 962-963 981 9BC 9C1-9C4 9CD 9E2-9E3 9FE
        A01-A02 A3C A41-A42 A47-A48 A4B-A4D A51 A70-A71 A75 A81-A82 ABC AC1-AC5 AC7-AC8 ACD AE2-AE3 AFA-AFF
        B01 B3C B3F B41-B44 B4D B55-B56 B62-B63 B82 BC0 BCD C00 C04 C3C C3E-C40 C46-C48 C4A-C4D C55-C56
        C62-C63 C81 CBC CBF CC6 CCC-CCD CE2-CE3 D00-D01 D3B-D3C D41-D44 D4D D62-D63 D81 DCA DD2-DD4 DD6 E31
        E34-E3A E47-E4E EB1 EB4-EBC EC8-ECE F18-F19 F35 F37 F39 F71-F7E F80-F84 F86-F87 F8D-F97 F99-FBC FC6
        102D-1030 1032-1037 1039-103A 103D-103E 1058-1059 105E-1060 1071-1074 1082 1085-1086 108D 109D
        115F-1160 135D-135F 1680 1712-1714 1732-1733 1752-1753 1772-1773 17B4-17B5 17B7-17BD 17C6 17C9-17D3
        17DD 180B-180F 1885-1886 18A9 1920-1922 1927-1928 1932 1939-193B 1A17-1A18 1A1B 1A56 1A58-1A5E 1A60
        1A62 1A65-1A6C 1A73-1A7C 1A7F 1AB0-1ACE 1B00-1B03 1B34 1B36-1B3A 1B3C 1B42 1B6B-1B73 1B80-1B81
        1BA2-1BA5 1BA8-1BA9 1BAB-1BAD 1BE6 1BE8-1BE9 1BED 1BEF-1BF1 1C2C-1C33 1C36-1C37 1CD0-1CD2 1CD4-1CE0
        1CE2-1CE8 1CED 1CF4 1CF8-1CF9 1DC0-1DFF 2000-200F 2028-202F 205F-206F 20D0-20F0 2800 2CEF-2CF1 2D7F
        2DE0-2DFF 3000 302A-302D 3099-309A 3164 A66F-A672 A674-A67D A69E-A69F A6F0-A6F1 A802 A806 A80B
        A825-A826 A82C A8C4-A8C5 A8E0-A8F1 A8FF A926-A92D A947-A951 A980-A982 A9B3 A9B6-A9B9 A9BC-A9BD A9E5
        AA29-AA2E AA31-AA32 AA35-AA36 AA43 AA4C AA7C AAB0 AAB2-AAB4 AAB7-AAB8 AABE-AABF AAC1 AAEC-AAED AAF6
        ABE5 ABE8 ABED FB1E FE00-FE0F FE20-FE2F FEFF FFA0 FFF0-FFFB 101FD 102E0 10376-1037A 10A01-10A03
        10A05-10A06 10A0C-10A0F 10A38-10A3A 10A3F 10AE5-10AE6 10D24-10D27 10EAB-10EAC 10EFD-10EFF
        10F46-10F50 10F82-10F85 11001 11038-11046 11070 11073-11074 1107F-11081 110B3-110B6 110B9-110BA
        110BD 110C2 110CD 11100-11102 11127-1112B 1112D-11134 11173 11180-11181 111B6-111BE 111C9-111CC
        111CF 1122F-11231 11234 11236-11237 1123E 11241 112DF 112E3-112EA 11300-11301 1133B-1133C 11340
        11366-1136C 11370-11374 11438-1143F 11442-11444 11446 1145E 114B3-114B8 114BA 114BF-114C0
        114C2-114C3 115B2-115B5 115BC-115BD 115BF-115C0 115DC-115DD 11633-1163A 1163D 1163F-11640 116AB
        116AD 116B0-116B5 116B7 1171D-1171F 11722-11725 11727-1172B 1182F-11837 11839-1183A 1193B-1193C
        1193E 11943 119D4-119D7 119DA-119DB 119E0 11A01-11A0A 11A33-11A38 11A3B-11A3E 11A47 11A51-11A56
        11A59-11A5B 11A8A-11A96 11A98-11A99 11C30-11C36 11C38-11C3D 11C3F 11C92-11CA7 11CAA-11CB0
        11CB2-11CB3 11CB5-11CB6 11D31-11D36 11D3A 11D3C-11D3D 11D3F-11D45 11D47 11D90-11D91 11D95 11D97
        11EF3-11EF4 11F00-11F01 11F36-11F3A 11F40 11F42 13430-13440 13447-13455 16AF0-16AF4 16B30-16B36
        16F4F 16F8F-16F92 16FE4 1BC9D-1BC9E 1BCA0-1BCA3 1CF00-1CF2D 1CF30-1CF46 1D167-1D169 1D173-1D182
        1D185-1D18B 1D1AA-1D1AD 1D242-1D244 1DA00-1DA36 1DA3B-1DA6C 1DA75 1DA84 1DA9B-1DA9F 1DAA1-1DAAF
        1E000-1E006 1E008-1E018 1E01B-1E021 1E023-1E024 1E026-1E02A 1E08F 1E130-1E136 1E2AE 1E2EC-1E2EF
        1E4EC-1E4EF 1E8D0-1E8D6 1E944-1E94A E0000-E0FFF
        """

    /// The code points a table names: hex numbers and ranges of them, apart by white space.
    private static func scalars(in table: String) -> Set<UInt32> {
        var values: Set<UInt32> = []
        for word in table.split(whereSeparator: \.isWhitespace) {
            let ends = word.split(separator: "-").compactMap { UInt32($0, radix: 16) }
            guard let first = ends.first, let last = ends.last else { continue }
            values.formUnion(first...last)
        }
        return values
    }

    /// Every scalar the device knows as of the tables' Unicode version; a character added since has no verdict
    /// from the backend to compare with.
    private static var everyScalar: [Unicode.Scalar] {
        (0...0x10FFFF).compactMap { Unicode.Scalar(UInt32($0)) }.filter { scalar in
            guard let age = scalar.properties.age else { return true }
            return age.major < 15 || (age.major == 15 && age.minor == 0)
        }
    }

    /// What Unicode classed anew after the tables' version: U+1171E, an Ahom sign that was a mark drawn on its
    /// letter in 15.0 and stands beside it since 16.0. A name of that sign alone is the one text the two judge
    /// apart, until the backend's Java carries the newer tables.
    private static let reclassified: Set<UInt32> = [0x1171E]

    private static func disagreements(with table: String, of rule: (Unicode.Scalar) -> Bool) -> [String] {
        let expected = scalars(in: table)
        return everyScalar.filter { !reclassified.contains($0.value) && rule($0) != expected.contains($0.value) }
            .map { String($0.value, radix: 16) }
    }

    @Test func everyScalarIsTrimmedExactlyWhereTheBackendStripsIt() {
        #expect(Self.disagreements(with: Self.padding) { String($0).trimmed.isEmpty }.isEmpty)
        #expect(Self.disagreements(with: Self.padding, of: \.isPadding).isEmpty)
    }

    @Test func everyScalarBreaksALineExactlyWhereTheBackendSaysSo() {
        #expect(Self.disagreements(with: Self.breaksItsLine) { String($0).breaksItsLine }.isEmpty)
    }

    @Test func everyScalarShowsNothingExactlyWhereTheBackendSaysSo() {
        #expect(Self.disagreements(with: Self.showsNothing) { String($0).showsNothing }.isEmpty)
    }

    /// The tables are the whole of their rule: nothing was cut on the way into this file.
    @Test func theTablesHoldWhatTheBackendPrinted() {
        #expect(Self.scalars(in: Self.padding).count == 132)
        #expect(Self.scalars(in: Self.breaksItsLine).count == 76)
        #expect(Self.scalars(in: Self.showsNothing).count == 6026)
    }
}
