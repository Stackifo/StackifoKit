import Foundation

/// Parsing helpers for Stackifo timestamps.
///
/// The API emits `created` as a `"yyyy-MM-dd HH:mm:ss"` string in **Europe/London
/// wall-clock time** (the server's MySQL runs in that zone and `events.created`
/// stores the local literal — it is *not* UTC). Parsing in `Europe/London`
/// resolves GMT vs BST automatically and yields the correct absolute instant on
/// any device. Display formatters should then use the device's own time zone.
public enum StackifoDate {

    /// The time zone the API's timestamps are expressed in.
    public static let apiTimeZone = TimeZone(identifier: "Europe/London")!

    /// Formatter used to parse API timestamps. Fixed format + POSIX locale.
    public static let parser: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = apiTimeZone
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    /// Parse an API timestamp string into a `Date`, or `nil` if malformed.
    public static func date(from apiString: String) -> Date? {
        parser.date(from: apiString)
    }
}

public extension String {
    /// Interpret this string as a Stackifo API timestamp.
    /// See ``StackifoDate`` for why parsing uses Europe/London.
    var asStackifoDate: Date? { StackifoDate.date(from: self) }
}
