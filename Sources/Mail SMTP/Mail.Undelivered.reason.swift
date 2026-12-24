#if SMTP
    public import Mail
    public import SMTP

    extension Mail.Undelivered {

        public init(_ error: SMTP.Error) {
            switch error.retry {
            case .sensible: self = .unavailable

            case .uncertain:
                self = .refused(reason: "the connection was lost after the letter was sent, so the server may have taken it")

            case .pointless:
                switch error {
                case .refused(_, let reply): self = .refused(reason: Self.reason(reply))
                case .oversized(let limit): self = .refused(reason: "larger than the \(UInt(limit)) bytes the server takes")
                default: self = .refused(reason: "\(error)")
                }
            }
        }

        static func reason(_ reply: IETF.RFC.`5321`.Reply) -> Swift.String {
            "\(reply.code) " + reply.lines.map { "\($0)" }.joined(separator: " ")
        }
    }
#endif
