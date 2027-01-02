import Email
import IETF_RFC_5322
import Mail
import Mail_Test_Support
import Testing

@Suite struct `Mail.Laws Tests` {
    static func sender(refusing refused: Mail.Undelivered?, alone: Mail.Undelivered?) -> Mail.Sender {
        Mail.Sender(
            sendLetter: { _ throws(Mail.Undelivered) in
                if let alone { throw alone }
            },
            sendLetters: { input in
                input.letters.map { _ in
                    guard let refused else { return .success(()) }
                    return .failure(refused)
                }
            }
        )
    }

    static func letter() throws -> Email {
        try Email(
            to: [Email.Address("reader@example.com")],
            from: Email.Address("writer@example.com"),
            date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
            subject: "An invented subject",
            body: .text("An invented text")
        )
    }

    @Test(arguments: [nil, Mail.Undelivered.unavailable])
    func `a sender that answers each letter alike keeps the laws`(refused: Mail.Undelivered?) async throws {
        let sender = Self.sender(refusing: refused, alone: refused)
        let letter = try Self.letter()
        #expect(await Mail.Laws.answers(sender, [letter, letter]))
        #expect(await Mail.Laws.agrees(sender, letter))
    }

    @Test func `a sender whose batch hides a refusal breaks them`() async throws {
        let letter = try Self.letter()
        #expect(await !Mail.Laws.agrees(Self.sender(refusing: nil, alone: .unavailable), letter))
        #expect(await !Mail.Laws.agrees(Self.sender(refusing: .unavailable, alone: nil), letter))
    }
}
