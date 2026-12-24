package import Byte
package import Email
import IETF_RFC_5322

extension Mail {

    package static func bytes(of letter: Email) throws(Mail.Undelivered) -> [Byte] {
        let message: IETF.RFC.`5322`.Message
        do throws(Email.Conversion.Error) {
            message = try IETF.RFC.`5322`.Message(from: letter)
        } catch {
            switch error {
            case .header, .headerField: throw .unsupported(.headers)
            case .address, .contentType, .message, .messageID: throw .refused(reason: nil)
            }
        }
        var bytes: [Byte] = []
        IETF.RFC.`5322`.Message.serialize(message, into: &bytes)
        return bytes
    }
}
