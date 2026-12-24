# mail

Sending mail: one sender interface over the letter of email

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/mail", branch: "main")`
- `.product(name: "Mail", package: "mail")`
- `.product(name: "Mail Outbox", package: "mail")`
- `.product(name: "Mail SMTP", package: "mail")`, which needs `traits: ["SMTP"]` on the `.package` line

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
- `Mail.Sender` (struct)
- `Mail.Sender.Interface` (protocol)
- `Mail.Undelivered` (enum)
- `Mail.Undelivered.Field` (enum)

## Operations

### `Mail.Sender`

- `send(_:)`
- `send(_:)`
