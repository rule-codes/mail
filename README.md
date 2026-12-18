# mail

Use this package to send mail: one letter (an `Email` of the email package) or a list of letters, through any vendor.

Class: library.

## Products

- `Mail` (library)
- `Mail Outbox` (library, trait `FileSystem`)

## Interface

- `Mail.Sender` (`@Interface`): `send(_ letter:)` throws `Mail.Undelivered`; `send(_ letters:)` answers one result per letter, in the same order.
- `Mail.Sender.sending(_:)` makes a sender from a single send; its batch is that send, letter by letter.
- `Mail.Undelivered`: `refused`, `unavailable`, `unsupported(Mail.Undelivered.Field)`.
- `Mail.Sender.outbox(folder:)` writes each letter as a numbered `.eml` file.

A sender sends every field of the letter, or throws `unsupported` with the field. The letter only: no tags, metadata, send time, idempotency key or tracking.
