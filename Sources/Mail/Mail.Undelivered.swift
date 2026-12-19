extension Mail {

    public enum Undelivered: Swift.Error, Hashable, Sendable {

        case refused

        case unavailable

        case unsupported(Field)
    }
}
