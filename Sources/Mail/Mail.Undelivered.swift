extension Mail {

    /// Why a sender did not send a letter.
    public enum Undelivered: Swift.Error, Hashable, Sendable {

        /// The vendor will not take this letter: a bad or suppressed address.
        case refused

        /// The vendor could not be reached, or asked to try later.
        case unavailable

        /// This sender cannot send the named field of this letter.
        case unsupported(Field)
    }
}

extension Mail.Undelivered {

    /// A field of a letter.
    public enum Field: Swift.String, Hashable, Sendable, CaseIterable {
        case to
        case from
        case replyTo
        case cc
        case bcc
        case date
        case subject
        case text
        case html
        case attachments
        case headers
    }
}
