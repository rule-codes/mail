extension Mail.Undelivered {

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
