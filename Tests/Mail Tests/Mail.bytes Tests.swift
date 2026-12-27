import Byte
import IETF_RFC_5322
import Mail
import Testing

@Suite
struct `Mail.bytes Tests` {

    @Test func `a letter's bytes hold its subject and body and do not name its Bcc recipient`() throws {
        let letter = try Email(
            to: [Email.Address("person@example.com")],
            from: Email.Address("sender@example.com"),
            bcc: [Email.Address("hidden@example.com")],
            date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
            subject: "Hello",
            body: .text("Good day.")
        )
        let text = Swift.String(decoding: try Mail.bytes(of: letter).map(\.bitPattern), as: UTF8.self)
        #expect(text.contains("Subject: Hello\r\n"))
        #expect(text.contains("Good day."))
        #expect(!text.contains("hidden@example.com"))
    }

    private func letter(_ name: IETF.RFC.`5322`.Header.Name, _ value: Swift.String) throws -> Email {
        try Email(
            to: [Email.Address("person@example.com")],
            from: Email.Address("sender@example.com"),
            date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
            subject: "Hello",
            body: .text("Good day."),
            additionalHeaders: [IETF.RFC.`5322`.Header(name: name, value: try .init(value))]
        )
    }

    @Test func `a header that its own field cannot read is unsupported`() throws {
        let letter = try letter(.sender, "no address")
        #expect(throws: Mail.Undelivered.unsupported(.headers)) { try Mail.bytes(of: letter) }
    }

    @Test func `a message identifier that is none refuses the letter`() throws {
        let letter = try letter(.messageId, "no identifier")
        #expect(throws: Mail.Undelivered.refused(reason: nil)) { try Mail.bytes(of: letter) }
    }
}
