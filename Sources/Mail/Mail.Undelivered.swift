extension Mail {

    public enum Undelivered: Swift.Error, Hashable, Sendable {

        case refused(reason: Swift.String?)

        case unavailable

        case unsupported(Field)
    }
}
