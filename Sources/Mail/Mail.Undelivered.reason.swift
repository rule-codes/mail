extension Mail.Undelivered {

    public static func reason(_ text: Swift.String?) -> Swift.String? {
        guard let text else { return nil }
        let words = text.split(whereSeparator: { $0.isWhitespace }).filter { !$0.contains("@") }
        return words.isEmpty ? nil : words.joined(separator: " ")
    }
}
