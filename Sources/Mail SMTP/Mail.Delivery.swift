#if SMTP
    public import Mail

    extension Mail {

        public struct Delivery: Hashable, Sendable {
            public let accepted: [Email.Address]

            public let refused: [Refusal]

            public init(accepted: [Email.Address], refused: [Refusal]) {
                self.accepted = accepted
                self.refused = refused
            }
        }
    }

    extension Mail.Delivery {

        public var undelivered: Mail.Undelivered? {
            guard !refused.isEmpty else { return nil }
            if accepted.isEmpty, refused.contains(where: { $0.retry == .sensible }) { return .unavailable }
            let failures = refused.map { refusal in
                guard case .refused(let reason?) = refusal.reason else { return "\(refusal.address.address) for now" }
                return "\(refusal.address.address): \(reason)"
            }
            let taken = accepted.map(\.address).joined(separator: ", ")
            let start = accepted.isEmpty ? "refused " : "taken for \(taken), refused "
            return .refused(reason: start + failures.joined(separator: "; "))
        }
    }
#endif
