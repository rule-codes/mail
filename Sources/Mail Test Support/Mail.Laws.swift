public import Email
public import Mail

extension Mail {
    public enum Laws {}
}

extension Mail.Laws {
    public static func answers(_ sender: some Mail.Sender.Interface, _ letters: [Email]) async -> Bool {
        await sender.send(letters).count == letters.count
    }

    public static func agrees(_ sender: some Mail.Sender.Interface, _ letter: Email) async -> Bool {
        var alone: Mail.Undelivered?
        do throws(Mail.Undelivered) {
            try await sender.send(letter)
        } catch {
            alone = error
        }
        let together = await sender.send([letter])
        guard together.count == 1 else { return false }
        guard case .failure(let undelivered) = together[0] else { return alone == nil }
        return alone == undelivered
    }
}
