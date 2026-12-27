#if SMTP
    public import IETF_RFC_5321
    public import Mail
    public import SMTP
    public import Stream

    extension Mail.Sender {

        public static func smtp<
            Reader: Stream.Reader & Sendable & ~Copyable,
            Writer: Stream.Writer & Sendable & ~Copyable
        >(
            as host: IETF.RFC.`5321`.Host,
            security: SMTP.Security,
            credential: SMTP.Credential? = nil,
            exposure: SMTP.Exposure = .encrypted,
            connect: @escaping @Sendable () async throws(Mail.Undelivered) -> Stream.Duplex<Reader, Writer>
        ) -> Mail.Sender where Reader.End == Void, Writer.End == Void, Reader.Failure == Writer.Failure {
            let open: @Sendable () async throws(Mail.Undelivered) -> SMTP.Client = { () async throws(Mail.Undelivered) in
                let stream = try await connect()
                let client: SMTP.Client
                do throws(SMTP.Error) {
                    client = try await SMTP.Client.open(over: stream, as: host, security: security, exposure: exposure)
                } catch {
                    throw Mail.Undelivered(error)
                }
                guard let credential else { return client }
                do throws(SMTP.Error) {
                    try await client.authenticate(credential)
                } catch {
                    await client.quit()
                    throw Mail.Undelivered(error)
                }
                return client
            }
            return Mail.Sender(
                sendLetter: { input throws(Mail.Undelivered) in
                    let client = try await open()
                    let result = await Self.result(of: input.letter, by: client)
                    await client.quit()
                    if case .failure(let undelivered) = result { throw undelivered }
                },
                sendLetters: { input in
                    guard !input.letters.isEmpty else { return [] }
                    let client: SMTP.Client
                    do throws(Mail.Undelivered) {
                        client = try await open()
                    } catch {
                        return input.letters.map { _ in .failure(error) }
                    }
                    var results: [Result<Void, Mail.Undelivered>] = []
                    results.reserveCapacity(input.letters.count)
                    for letter in input.letters {
                        results.append(await Self.result(of: letter, by: client))
                    }
                    await client.quit()
                    return results
                }
            )
        }

        private static func result(of letter: Email, by client: SMTP.Client) async -> Result<Void, Mail.Undelivered> {
            do throws(Mail.Undelivered) {
                if let undelivered = try await client.deliver(letter).undelivered { throw undelivered }
                return .success(())
            } catch {
                return .failure(error)
            }
        }
    }
#endif
