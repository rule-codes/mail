public import Email
public import Interface

extension Mail {

    @Interface(inputConformances: ["Swift.Sendable"])
    public struct Sender: Sender.Interface, Sendable {
        public protocol Interface {
            func send(_ letter: Email) async throws(Mail.Undelivered)

            func send(_ letters: [Email]) async -> [Result<Void, Mail.Undelivered>]
        }
    }
}
