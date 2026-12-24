#if SMTP
    public import Mail
    public import SMTP

    extension Mail.Delivery {

        public struct Refusal: Hashable, Sendable {
            public let address: Email.Address

            public let reason: Mail.Undelivered

            public let retry: SMTP.Retry

            public init(address: Email.Address, reason: Mail.Undelivered, retry: SMTP.Retry) {
                self.address = address
                self.reason = reason
                self.retry = retry
            }
        }
    }

    extension Mail.Delivery.Refusal {

        init(_ address: Email.Address, _ reply: IETF.RFC.`5321`.Reply) {
            let isForNow = reply.code.recipientClass == .transientNegative
            self.init(
                address: address,
                reason: isForNow ? .unavailable : .refused(reason: Mail.Undelivered.reason(reply)),
                retry: isForNow ? .sensible : .pointless
            )
        }
    }
#endif
