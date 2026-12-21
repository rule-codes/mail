#if FileSystem
    public import Mail
    public import File_System
    import IETF_RFC_5322

    extension Mail.Sender {

        public static func outbox(folder: File.Path) -> Mail.Sender {
            Mail.Sender(
                sendLetter: { input throws(Mail.Undelivered) in
                    try Mail.Outbox(folder: folder).write(input.letter)
                },
                sendLetters: { input in
                    Mail.Outbox(folder: folder).write(input.letters)
                }
            )
        }
    }

    extension Mail {

        struct Outbox: Sendable {
            let folder: File.Path
        }
    }

    extension Mail.Outbox {

        func write(_ letters: [Email]) -> [Result<Void, Mail.Undelivered>] {
            var results: [Result<Void, Mail.Undelivered>] = []
            results.reserveCapacity(letters.count)
            for letter in letters {
                do throws(Mail.Undelivered) {
                    try write(letter)
                    results.append(.success(()))
                } catch {
                    results.append(.failure(error))
                }
            }
            return results
        }

        @discardableResult
        func write(_ letter: Email) throws(Mail.Undelivered) -> File.Path {
            let message: IETF.RFC.`5322`.Message
            do throws(Email.Conversion.Error) {
                message = try IETF.RFC.`5322`.Message(from: letter)
            } catch {
                switch error {
                case .header: throw .unsupported(.headers)
                case .address, .contentType, .message, .messageID: throw .refused(reason: nil)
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
                } catch  where error.isDestinationExists {
                    number += 1
                } catch {
                    throw .unavailable
                }
            }
        }
    }
#endif
