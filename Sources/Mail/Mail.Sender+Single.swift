public import Email

extension Mail.Sender {

    /// A sender that has no batch call of its own: its batch is its single send, letter by letter, in order.
    public static func sending(
        _ send: @escaping @Sendable (Email) async throws(Mail.Undelivered) -> Void
    ) -> Mail.Sender {
        Mail.Sender(
            sendLetter: { input async throws(Mail.Undelivered) in
                try await send(input.letter)
            },
            sendLetters: { input async in
                var results: [Result<Void, Mail.Undelivered>] = []
                results.reserveCapacity(input.letters.count)
                for letter in input.letters {
                    do throws(Mail.Undelivered) {
                        try await send(letter)
                        results.append(.success(()))
                    } catch {
                        results.append(.failure(error))
                    }
                }
                return results
            }
        )
    }
}
