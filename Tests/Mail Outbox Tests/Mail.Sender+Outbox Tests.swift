#if FileSystem
    import File_System
    import File_System_Test_Support
    import Mail_Outbox
    import Standard_Library_Extensions_Test_Support
    import Testing

    import IETF_RFC_5322

    private func letter(_ subject: Swift.String) throws -> Email {
        try Email(
            to: [Email.Address("person@example.com")],
            from: Email.Address("sender@example.com"),
            subject: subject,
            text: "Hello.",
            date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200)
        )
    }

    @Suite(.hang)
    struct `Mail.Sender+Outbox Tests` {

        @Test func `letters sent through the outbox appear as numbered files and never overwrite`() async throws {
            try await File.Directory.temporary { folder in
                let inner = try folder.path / File.Path.Component("Mail")
                let sender = Mail.Sender.outbox(folder: inner)
                try await sender.send(try letter("First"))
                let results = await sender.send([try letter("Second")])
                #expect(results.count == 1)
                if case .failure = results[0] { Issue.record("the letter was not written") }
                let names = try File.Directory(inner).files().map(\.name.string).sorted()
                #expect(names == ["Letter 2.eml", "Letter.eml"])
                let first = Swift.String(decoding: try File(inner / File.Path.Component("Letter.eml")).read.bytes(), as: UTF8.self)
                #expect(first.contains("Subject: First"))
            }
        }

        @Test func `a batch through the outbox answers one result per letter in order`() async throws {
            try await File.Directory.temporary { folder in
                let sender = Mail.Sender.outbox(folder: folder.path)
                let results = await sender.send([try letter("One"), try letter("Two"), try letter("Three")])
                #expect(results.count == 3)
                for result in results {
                    if case .failure = result { Issue.record("a letter was not written") }
                }
                let names = try File.Directory(folder.path).files().map(\.name.string).sorted()
                #expect(names == ["Letter 2.eml", "Letter 3.eml", "Letter.eml"])
                let third = Swift.String(
                    decoding: try File(folder.path / File.Path.Component("Letter 3.eml")).read.bytes(),
                    as: UTF8.self
                )
                #expect(third.contains("Subject: Three"))
            }
        }

        @Test func `an outbox whose folder cannot be made is unavailable, for each letter`() async throws {
            try await File.Directory.temporary { folder in
                let taken = try folder.path / File.Path.Component("taken")
                try File(taken).write.atomic("")
                let sender = Mail.Sender.outbox(folder: try taken / File.Path.Component("Mail"))
                await #expect(throws: Mail.Undelivered.unavailable) { try await sender.send(try letter("One")) }
                let results = await sender.send([try letter("One"), try letter("Two")])
                #expect(results.map(failure) == [.unavailable, .unavailable])
            }
        }

        #if os(Linux)
            @Test func `a folder that takes no file is unavailable`() async throws {
                let sender = Mail.Sender.outbox(folder: "/proc")
                await #expect(throws: Mail.Undelivered.unavailable) { try await sender.send(try letter("One")) }
            }
        #endif

        @Test func `a letter that has no bytes is not written, and those beside it are`() async throws {
            try await File.Directory.temporary { folder in
                let bad = try Email(
                    to: [Email.Address("person@example.com")],
                    from: Email.Address("sender@example.com"),
                    date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: 1_609_459_200),
                    subject: "Bad",
                    body: .text("Hello."),
                    additionalHeaders: [IETF.RFC.`5322`.Header(name: .messageId, value: try .init("no identifier"))]
                )
                let results = await Mail.Sender.outbox(folder: folder.path).send([try letter("One"), bad, try letter("Two")])
                #expect(results.map(failure) == [nil, .refused(reason: nil), nil])
                #expect(try File.Directory(folder.path).files().count == 2)
            }
        }
    }

    private func failure(_ result: Result<Void, Mail.Undelivered>) -> Mail.Undelivered? {
        if case .failure(let undelivered) = result { undelivered } else { nil }
    }
#endif
