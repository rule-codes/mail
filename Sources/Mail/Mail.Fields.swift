import Byte
public import Email
import IETF_RFC_5322

extension Mail {

    public struct Fields {
        public let from: Swift.String
        public let to: [Swift.String]
        public let subject: Swift.String
        public let cc: [Swift.String]?
        public let bcc: [Swift.String]?
        public let replyTo: [Swift.String]?
        public let headers: [Swift.String: Swift.String]?
        public let html: Swift.String?
        public let text: Swift.String?

        public init(_ letter: Email) throws(Mail.Undelivered) {
            switch letter.body {
            case .text(let bytes, _):
                text = Swift.String(decoding: bytes, as: UTF8.self)
                html = nil

            case .html(let bytes, _):
                text = nil
                html = Swift.String(decoding: bytes, as: UTF8.self)

            case .multipart:
                guard let plain = letter.body.text(of: "plain") else { throw .unsupported(.attachments) }
                guard let markup = letter.body.text(of: "html") else { throw .unsupported(.attachments) }
                text = plain
                html = markup
            }
            var headers: [Swift.String: Swift.String] = [:]
            for header in letter.additionalHeaders {
                let name = header.name.description
                guard headers.updateValue(header.value.description, forKey: name) == nil else { throw .unsupported(.headers) }
            }
            guard let sender = letter.from.rfc5322 else { throw .unsupported(.from) }
            from = sender.description
            to = letter.to.map { $0.description }
            subject = letter.subject
            cc = letter.cc.map { $0.map { $0.description } }
            bcc = letter.bcc.map { $0.map { $0.description } }
            replyTo = letter.replyTo.map { [$0.description] }
            self.headers = headers.isEmpty ? nil : headers
        }
    }
}
