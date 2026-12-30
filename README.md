# mail

Sending mail: one sender interface over the letter of email

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/mail", branch: "main")`
- `.product(name: "Mail", package: "mail")`
- `.product(name: "Mail Outbox", package: "mail")`
- `.product(name: "Mail SMTP", package: "mail")`, which needs `traits: ["SMTP"]` on the `.package` line

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Mail` (library)
- `Mail Outbox` (library)
- `Mail SMTP` (library)

## Traits

- `FileSystem`
- `SMTP`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Mail

- `Mail` (enum)
- `Mail.Fields` (struct)
- `Mail.Sender` (struct)
- `Mail.Sender.Interface` (protocol)
- `Mail.Undelivered` (enum)
- `Mail.Undelivered.Field` (enum)

### Mail_SMTP

- `Mail.Delivery` (struct)
- `Mail.Delivery.Refusal` (struct)

## Operations

### `Mail.Sender`

- `send(_:)`
- `send(_:)`
