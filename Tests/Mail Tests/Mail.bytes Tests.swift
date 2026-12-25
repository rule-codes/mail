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
}
