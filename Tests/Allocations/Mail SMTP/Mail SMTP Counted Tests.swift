#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Email
    import IETF_RFC_5322
    import Mail_SMTP
    import SMTP
    import Stream
    import Testing

    private struct Replies: Stream.Reader {
        var lines: [[Byte]]
        var next = 0

        mutating func read(into output: inout OutputSpan<Byte>) async throws(Never) -> Void? {
            guard next < lines.count else { return () }
            for byte in lines[next] { output.append(byte) }
            next += 1
            return nil
        }

        consuming func close() async {}
    }

    private struct Discard: Stream.Writer {
        mutating func write(_ bytes: Span<Byte>) async throws(Never) {}

        consuming func finish(_ bytes: Span<Byte>, _ end: Void) async throws(Never) {}

        consuming func close() async {}
    }

    extension Allocations {
        @Test
        func `Mail.Delivery values`() throws {
            let address = try Email.Address("ann@mail.test")
            let addresses = [address]
            let refusal = Mail.Delivery.Refusal(address: address, reason: .unavailable, retry: .sensible)
            let refusals = [refusal]
            let delivery = Mail.Delivery(accepted: [], refused: refusals)
            Self.record("Mail.Delivery.init(accepted:refused:)", expected: 0) {
                Benchmark.consume(Mail.Delivery(accepted: addresses, refused: refusals))
            }
            Self.record("Mail.Delivery.Refusal.init(address:reason:retry:)", expected: 0) {
                Benchmark.consume(Mail.Delivery.Refusal(address: address, reason: .unavailable, retry: .sensible))
            }
            Self.record("Mail.Delivery.undelivered", expected: 0) { Benchmark.consume(delivery.undelivered) }
        }

        @Test
        func `Mail.Sender.smtp(as:security:credential:exposure:connect:) makes a sender`() throws {
            let host = try IETF.RFC.`5321`.Host("home.test")
            Self.record("Mail.Sender.smtp(as:security:credential:exposure:connect:)", expected: 3) {
                Benchmark.consume(
                    Mail.Sender.smtp(
                        as: host,
                        security: .none,
                        connect: { () throws(Mail.Undelivered) -> Stream.Duplex<Replies, Discard> in throw .unavailable }
                    )
                )
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `SMTP.Client.deliver(_:) sends a letter to a server in memory`() async throws {
            let letter = try Email(
                to: [try Email.Address("ann@mail.test")],
                from: Email.Address("me@home.test"),
                date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
                subject: "Hello",
                body: .text("Good day.")
            )
            let lines = ["220 mail.test", "250 mail.test", "250 OK", "250 OK", "354 go on", "250 OK"]
            let stream = Stream.Duplex(reader: Replies(lines: lines.map { [Byte](utf8: $0 + "\r\n") }), writer: Discard())
            let client = try await SMTP.Client.open(over: stream, as: .init("home.test"), security: .none)
            var delivery: Mail.Delivery?
            await Self.record("SMTP.Client.deliver(_:)", expected: 119) {
                do throws(Mail.Undelivered) {
                    delivery = try await client.deliver(letter)
                } catch {
                    Benchmark.consume(error)
                }
            }
            #expect(delivery?.accepted == letter.to)
            await client.quit()
        }
    }
#endif
