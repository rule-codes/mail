import IETF_RFC_5322
import Mail
import Testing

@Suite
struct `Mail.Fields Tests` {

    private func letter(_ body: Email.Body, headers: IETF.RFC.`5322`.Headers = []) throws -> Email {
        try Email(
            to: [Email.Address("person@example.com")],
            from: Email.Address("sender@example.com"),
            bcc: [Email.Address("hidden@example.com")],
            date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
            subject: "Hello",
            body: body,
            additionalHeaders: headers
        )
    }

    @Test func `a text letter gives its addresses and its text, and no markup`() throws {
        let fields = try Mail.Fields(letter(.text("Good day.")))
        #expect(fields.from == "sender@example.com")
        #expect(fields.to == ["person@example.com"])
        #expect(fields.bcc == ["hidden@example.com"])
        #expect(fields.cc == nil)
        #expect(fields.subject == "Hello")
        #expect(fields.text == "Good day.")
        #expect(fields.html == nil)
        #expect(fields.headers == nil)
    }

    @Test func `a header that stands twice is unsupported`() throws {
        let header = IETF.RFC.`5322`.Header(name: .sender, value: try .init("sender@example.com"))
        let letter = try letter(.text("Good day."), headers: [header, header])
        #expect(throws: Mail.Undelivered.unsupported(.headers)) { _ = try Mail.Fields(letter) }
    }
}
