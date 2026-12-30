import Mail
import Testing

@Suite
struct `Mail.Undelivered Tests` {

    @Test func `a reason keeps every word but those that hold an address`() {
        #expect(Mail.Undelivered.reason("the address  person@example.com is\nblocked") == "the address is blocked")
        #expect(Mail.Undelivered.reason("person@example.com") == nil)
        #expect(Mail.Undelivered.reason(nil) == nil)
    }
}
