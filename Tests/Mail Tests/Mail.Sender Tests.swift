import Mail
import Synchronization
import Testing

import IETF_RFC_5322

private func letter(_ subject: String) throws -> Email {
    try Email(
        to: [Email.Address("person@example.com")],
        from: Email.Address("sender@example.com"),
        subject: subject,
        text: "Hello.",
        date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200)
    )
}

extension Result {
    fileprivate var failure: Failure? {
        if case .failure(let error) = self { return error }
        return nil
    }
}

@Suite
struct `Mail.Sender Tests` {

    @Test func `a batch from a single send answers one result per letter in order`() async throws {
        let sent = Mutex<[String]>([])
        let sender = Mail.Sender.sending { letter throws(Mail.Undelivered) in
            if letter.subject == "Bad" { throw .refused }
            if letter.subject == "Cc" { throw .unsupported(.cc) }
            sent.withLock { $0.append(letter.subject) }
        }
        let results = await sender.send([try letter("One"), try letter("Bad"), try letter("Cc"), try letter("Two")])
        #expect(results.count == 4)
        #expect(results.map(\.failure) == [nil, .refused, .unsupported(.cc), nil])
        #expect(sent.withLock { $0 } == ["One", "Two"])
    }

    @Test func `a single send throws what the sender throws`() async throws {
        let sender = Mail.Sender.sending { _ throws(Mail.Undelivered) in throw .unavailable }
        await #expect(throws: Mail.Undelivered.unavailable) {
            try await sender.send(try letter("One"))
        }
    }

    @Test func `an empty batch answers no results`() async {
        let sender = Mail.Sender.sending { _ throws(Mail.Undelivered) in }
        #expect(await sender.send([]).isEmpty)
    }
}
