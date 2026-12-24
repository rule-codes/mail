#if SMTP
    public import Mail
    public import SMTP

    extension SMTP.Client {

        public func deliver(_ letter: Email) async throws(Mail.Undelivered) -> Mail.Delivery {
            let sender = try Self.mailbox(letter.from, in: .from)

            var addresses: [Email.Address] = []
            var recipients: [IETF.RFC.`5321`.Envelope.Recipient] = []
            let fields: [(Mail.Undelivered.Field, [Email.Address])] = [
                (.to, letter.to), (.cc, letter.cc ?? []), (.bcc, letter.bcc ?? []),
            ]
            for (field, listed) in fields {
                for address in listed where !addresses.contains(where: { $0.matches(address) }) {
                    addresses.append(address)
                    recipients.append(.init(.mailbox(try Self.mailbox(address, in: field))))
                }
            }

            let content = SMTP.Content(try Mail.bytes(of: letter))

            let envelope: IETF.RFC.`5321`.Envelope
            do throws(IETF.RFC.`5321`.Envelope.Error) {
                envelope = try IETF.RFC.`5321`.Envelope(from: .mailbox(sender), to: recipients)
            } catch {
                return Mail.Delivery(accepted: [], refused: [])
            }

            let answers: [SMTP.Recipient]
            do throws(SMTP.Error) {
                answers = try await send(SMTP.Letter(envelope, content)).recipients
            } catch {
                guard case .undeliverable(let refused) = error else { throw Mail.Undelivered(error) }
                answers = refused
            }

            var accepted: [Email.Address] = []
            var refused: [Mail.Delivery.Refusal] = []
            for (address, answer) in zip(addresses, answers) {
                if answer.isAccepted {
                    accepted.append(address)
                } else {
                    refused.append(Mail.Delivery.Refusal(address, answer.reply))
                }
            }
            return Mail.Delivery(accepted: accepted, refused: refused)
        }

        private static func mailbox(
            _ address: Email.Address,
            in field: Mail.Undelivered.Field
        ) throws(Mail.Undelivered) -> IETF.RFC.`5321`.Mailbox {
            guard let address = address.rfc5321 else { throw .unsupported(field) }
            return IETF.RFC.`5321`.Mailbox(address)
        }
    }
#endif
