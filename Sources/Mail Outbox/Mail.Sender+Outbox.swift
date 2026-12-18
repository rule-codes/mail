#if FileSystem
    public import Mail
    public import File_System
    import IETF_RFC_5322

    extension Mail.Sender {

        /// A sender that writes each letter as a numbered `.eml` file in `folder`, which it creates, and never overwrites a file.
        public static func outbox(folder: File.Path) -> Mail.Sender {
            .sending { letter throws(Mail.Undelivered) in
                try Mail.Outbox(folder: folder).write(letter)
            }
        }
    }

    extension Mail {

        struct Outbox: Sendable {
            let folder: File.Path
        }
    }

    extension Mail.Outbox {

        @discardableResult
        func write(_ letter: Email) throws(Mail.Undelivered) -> File.Path {
            let message: IETF.RFC.`5322`.Message
            do throws(Email.Conversion.Error) {
                message = try IETF.RFC.`5322`.Message(from: letter)
            } catch {
                switch error {
                case .header: throw .unsupported(.headers)
                case .address, .message, .messageID: throw .refused
                }
            }
            var bytes: [Byte] = []
            IETF.RFC.`5322`.Message.serialize(message, into: &bytes)

            do throws(File.System.Create.Directory.Error) {
                try File.System.Create.Directory.create(at: folder, intermediates: true ? .created : .required)
            } catch {
                throw .unavailable
            }

            let name = File.Path.Component(unchecked: "Letter.eml")
            let options = File.System.Write.Atomic.Options(strategy: .noClobber)
            var number = 1
            while true {
                let file = folder / name.numbered(Cardinal(UInt(clamping: number)))
                do throws(File.System.Write.Atomic.Error) {
                    try File.System.Write.Atomic.write(bytes.span, to: file, options: options)
                    return file
                } catch where error.isDestinationExists {
                    number += 1
                } catch {
                    throw .unavailable
                }
            }
        }
    }
#endif
