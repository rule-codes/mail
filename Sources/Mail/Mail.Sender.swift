public import Email
public import Interface

extension Mail {

    /// Sends letters. It carries the letter only: no tags, metadata, send time, idempotency key or tracking.
    @Interface
    public struct Sender: Sender.Interface, Sendable {
        public protocol Interface {
            /// Sends one letter, every field of it, or throws.
            func send(_ letter: Email) async throws(Mail.Undelivered)

            /// Sends any list of letters: one result per letter, in the order of the letters.
            func send(_ letters: [Email]) async -> [Result<Void, Mail.Undelivered>]
        }
    }
}
