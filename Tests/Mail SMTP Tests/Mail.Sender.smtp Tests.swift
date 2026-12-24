#if SMTP
    import Mail_SMTP
    import SMTP
    import SMTP_Test_Support
    import Stream
    import Stream_Test_Support
    import Synchronization
    import Testing

    import IETF_RFC_2045
    import IETF_RFC_5322

    private final class Line: Sendable {
        // SAFETY: a Mutex hands the one end to the sender's synchronous connect; no actor owns it.
        let end: Mutex<Stream.Memory.Duplex?>

        init(_ end: consuming sending Stream.Memory.Duplex) {
            self.end = Mutex(consume end)
        }

        func connect() throws(Mail.Undelivered) -> Stream.Memory.Duplex {
            guard let end = end.withLock({ $0.take() }) else { throw .unavailable }
            return end
        }
    }

    private func address(_ text: Swift.String) throws -> Email.Address {
        try Email.Address(text)
    }

    private func letter(
        _ subject: Swift.String = "Hello",
        to: [Swift.String] = ["ann@mail.test"],
        cc: [Swift.String]? = nil,
        bcc: [Swift.String]? = nil,
        body: Email.Body = .text("Good day.\nSecond line.")
    ) throws -> Email {
        try Email(
            to: to.map(address),
            from: address("me@home.test"),
            cc: cc.map { try $0.map(address) },
            bcc: bcc.map { try $0.map(address) },
            date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
            subject: subject,
            body: body
        )
    }

    private func run<Value: Sendable>(
        _ server: SMTP.Server = SMTP.Server(),
        security: SMTP.Security = .none,
        credential: SMTP.Credential? = nil,
        exposure: SMTP.Exposure = .encrypted,
        _ work: (Mail.Sender) async throws -> Value
    ) async throws -> (value: Value, visit: SMTP.Server.Visit) {
        let ends = Stream.Memory.pair()
        let line = Line(ends.first)
        var end: Stream.Memory.Duplex? = ends.second
        async let visit = server.serve(&end)
        let sender = Mail.Sender.smtp(
            as: try .init("home.test"),
            security: security,
            credential: credential,
            exposure: exposure,
            connect: { () throws(Mail.Undelivered) in try line.connect() }
        )
        let value = try await work(sender)
        return (value, await visit)
    }

    private func failure(of letter: Email, by sender: Mail.Sender) async -> Mail.Undelivered? {
        do throws(Mail.Undelivered) {
            try await sender.send(letter)
            return nil
        } catch {
            return error
        }
    }

    private func text(_ received: SMTP.Server.Received) -> Swift.String {
        Swift.String(decoding: received.content.map(\.bitPattern), as: UTF8.self)
    }

    private func paths(_ addresses: [Swift.String]) throws -> [IETF.RFC.`5321`.Path.Forward] {
        try addresses.map { .mailbox(try .init($0)) }
    }

    @Suite(.timeLimit(.minutes(1)))
    struct `Mail.Sender.smtp Tests` {

        @Test func `a letter reaches the server with its subject and both lines`() async throws {
            let (_, visit) = try await run { try await $0.send(try letter()) }
            let received = try #require(visit.letters.first)
            #expect(text(received).contains("Subject: Hello\r\n"))
            #expect(text(received).contains("Good day.\r\nSecond line."))
            #expect(visit.commands.last == "QUIT")
        }

        @Test func `the envelope holds to, cc and bcc with each recipient once`() async throws {
            let letter = try letter(
                to: ["ann@mail.test", "bob@mail.test"],
                cc: ["cas@mail.test", "ann@MAIL.test"],
                bcc: ["dee@mail.test", "bob@mail.test"]
            )
            let (_, visit) = try await run { try await $0.send(letter) }
            let expected = try paths(["ann@mail.test", "bob@mail.test", "cas@mail.test", "dee@mail.test"])
            #expect(visit.letters.map(\.envelope.forwardPaths) == [expected])
        }

        @Test func `the bytes of the letter have no Bcc line`() async throws {
            let letter = try letter(bcc: ["hidden@mail.test"])
            let (_, visit) = try await run { try await $0.send(letter) }
            let received = try #require(visit.letters.first)
            #expect(!text(received).lowercased().contains("bcc:"))
            #expect(!text(received).contains("hidden@mail.test"))
            #expect(received.envelope.recipients.count == 2)
        }

        @Test func `of three recipients the refused one is named and the other two get the letter`() async throws {
            let server = SMTP.Server(refusals: ["bob@mail.test": "550 5.1.1 no such user"])
            let letter = try letter(to: ["ann@mail.test", "bob@mail.test", "cas@mail.test"])
            let (undelivered, visit) = try await run(server) { await failure(of: letter, by: $0) }
            #expect(
                undelivered
                    == .refused(
                        reason: "taken for ann@mail.test, cas@mail.test, refused bob@mail.test: 550 5.1.1 no such user"
                    )
            )
            #expect(visit.letters.map(\.envelope.forwardPaths) == [try paths(["ann@mail.test", "cas@mail.test"])])
        }

        @Test func `a delivery says for each refused recipient why and whether to try again`() async throws {
            let server = SMTP.Server(
                refusals: ["bob@mail.test": "550 no", "cas@mail.test": "450 later", "dee@mail.test": "552 too many"]
            )
            let letter = try letter(to: ["ann@mail.test", "bob@mail.test", "cas@mail.test", "dee@mail.test"])
            let ends = Stream.Memory.pair()
            var end: Stream.Memory.Duplex? = ends.second
            async let visit = server.serve(&end)
            let client = try await SMTP.Client.open(over: ends.first, as: .init("home.test"), security: .none)
            let delivery = try await client.deliver(letter)
            await client.quit()
            _ = await visit
            #expect(delivery.accepted == [try address("ann@mail.test")])
            #expect(
                delivery.refused == [
                    .init(address: try address("bob@mail.test"), reason: .refused(reason: "550 no"), retry: .pointless),
                    .init(address: try address("cas@mail.test"), reason: .unavailable, retry: .sensible),
                    .init(address: try address("dee@mail.test"), reason: .unavailable, retry: .sensible),
                ]
            )
        }

        @Test func `552 to every recipient leaves the letter to be sent again`() async throws {
            let server = SMTP.Server(refusals: ["ann@mail.test": "552 too many recipients"])
            let (undelivered, _) = try await run(server) { await failure(of: try letter(), by: $0) }
            #expect(undelivered == .unavailable)
        }

        @Test(arguments: [
            ("550 no", Mail.Undelivered.refused(reason: "refused ann@mail.test: 550 no; bob@mail.test: 550 no")),
            ("450 later", .unavailable),
        ])
        func `when every recipient is refused no letter is sent`(reply: Swift.String, expected: Mail.Undelivered) async throws {
            let server = SMTP.Server(refusals: ["ann@mail.test": reply, "bob@mail.test": reply])
            let letter = try letter(to: ["ann@mail.test", "bob@mail.test"])
            let (undelivered, visit) = try await run(server) { await failure(of: letter, by: $0) }
            #expect(undelivered == expected)
            #expect(visit.letters.isEmpty)
        }

        @Test func `a server that says try later leaves the letter to be sent again`() async throws {
            let server = SMTP.Server(faults: [.sender: .reply("451 4.3.0 later")])
            let (undelivered, _) = try await run(server) { await failure(of: try letter(), by: $0) }
            #expect(undelivered == .unavailable)
        }

        @Test func `a connection lost after the last dot does not ask to be sent again`() async throws {
            let server = SMTP.Server(faults: [.letter: .end])
            let (undelivered, _) = try await run(server) { await failure(of: try letter(), by: $0) }
            #expect(
                undelivered
                    == .refused(reason: "the connection was lost after the letter was sent, so the server may have taken it")
            )
        }

        @Test func `several letters go over one connection and answer one result each in order`() async throws {
            let server = SMTP.Server(refusals: ["bob@mail.test": "550 no"])
            let letters = [try letter("One"), try letter("Two", to: ["bob@mail.test"]), try letter("Three")]
            let (results, visit) = try await run(server) { await $0.send(letters) }
            try #require(results.count == 3)
            #expect(results.map { if case .success = $0 { true } else { false } } == [true, false, true])
            #expect(visit.letters.count == 2)
            #expect(visit.commands.filter { $0.hasPrefix("EHLO") }.count == 1)
        }

        @Test func `an unreachable server fails every letter of a batch`() async throws {
            let sender = Mail.Sender.smtp(
                as: try .init("home.test"),
                security: .none,
                connect: { () throws(Mail.Undelivered) -> Stream.Memory.Duplex in throw .unavailable }
            )
            let results = await sender.send([try letter("One"), try letter("Two")])
            #expect(results.count == 2)
            for result in results {
                guard case .failure(.unavailable) = result else {
                    Issue.record("expected the server to be unavailable")
                    continue
                }
            }
        }

        @Test func `the caller's credential signs in before the letter`() async throws {
            let server = SMTP.Server(extensions: ["AUTH PLAIN"], passwords: ["me": "s3cret-word"])
            let credential = SMTP.Credential.password(user: try .init("me"), try .init("s3cret-word"))
            let (_, visit) = try await run(server, credential: credential, exposure: .anywhere) {
                try await $0.send(try letter())
            }
            #expect(visit.users == ["me"])
            #expect(visit.letters.count == 1)
        }

        @Test func `the caller's demand for TLS ends the sending at a server without it`() async throws {
            let other = IETF.RFC.`9525`.Reference.dns(try .init("mail.test"))
            let tls = TLS.Client(verification: .unverified)
            let (undelivered, visit) = try await run(security: .demanded(tls, to: other)) {
                await failure(of: try letter(), by: $0)
            }
            #expect(undelivered == .refused(reason: "unencryptable"))
            #expect(visit.letters.isEmpty)
        }

        @Test func `a letter with an attachment arrives with its name`() async throws {
            let attachment = Email.Attachment(
                filename: "notes.txt",
                type: .textPlain,
                content: [Byte](utf8: "attached")
            )
            let body = try Email.Body(text: "See the file.", attachments: [attachment])
            let letter = try letter(body: body)
            let (_, visit) = try await run { try await $0.send(letter) }
            let received = try #require(visit.letters.first)
            #expect(text(received).contains("multipart/mixed"))
            #expect(text(received).contains("notes.txt"))
        }

        @Test func `an address the server cannot be given is unsupported in its field`() async throws {
            let letter = try letter(cc: ["jürgen@mail.test"])
            let (undelivered, visit) = try await run { await failure(of: letter, by: $0) }
            #expect(undelivered == .unsupported(.cc))
            #expect(visit.letters.isEmpty)
        }
    }
#endif
