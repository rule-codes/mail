#if FileSystem
    import File_System
    import File_System_Test_Support
    import Mail_Outbox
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

    @Suite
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
    }
#endif
