import Foundation

// MARK: - Account / usage

/// Current-month event usage for the account.
public struct Usage: Decodable, Equatable {
    /// Events logged in the current calendar month, across all projects.
    public let current: Int
    /// Monthly cap for free accounts; `nil` for pro (unlimited) accounts.
    public let max: Int?
    /// `true` for pro accounts.
    public let unlimited: Bool
}

public struct AccountChannel: Decodable, Equatable {
    public let id: Int
    public let name: String
    public let slug: String
    public let icon: String?
}

public struct AccountProject: Decodable, Equatable {
    public let id: Int
    public let name: String
    public let slug: String
    public let channels: [AccountChannel]
}

/// Response of ``StackifoClient/me()``.
public struct Account: Decodable, Equatable {
    public let userID: Int
    public let projects: [AccountProject]
    public let events: Usage

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case projects
        case events
    }
}

// MARK: - Projects

public struct Project: Decodable, Equatable {
    public let id: Int
    /// Owning account ID — present in list responses, absent in single/create.
    public let user: Int?
    public let name: String
    public let slug: String
}

// MARK: - Channels

/// A channel as returned by the "all channels" listing (includes project info).
public struct ChannelSummary: Decodable, Equatable {
    public let id: Int
    public let name: String
    public let slug: String
    public let icon: String?
    public let projectID: Int
    public let projectName: String
    public let projectSlug: String

    enum CodingKeys: String, CodingKey {
        case id, name, slug, icon
        case projectID = "project_id"
        case projectName = "project_name"
        case projectSlug = "project_slug"
    }
}

/// A channel as returned by create.
public struct Channel: Decodable, Equatable {
    public let id: Int
    public let projectID: Int
    public let name: String
    public let slug: String
    public let icon: String?
}

public struct DailyCount: Decodable, Equatable {
    public let date: String
    public let count: Int
}

public struct HourlyCount: Decodable, Equatable {
    public let hour: Int
    public let count: Int
}

/// A channel enriched with a chart series (from the project channels endpoint).
public struct ProjectChannel: Decodable, Equatable {
    public let id: Int
    public let name: String
    public let slug: String
    public let icon: String?
    public let projectID: Int
    /// Populated when `range` is a multi-day range.
    public let dailyCounts: [DailyCount]?
    /// Populated when `range == .today` (24 entries, hours 0–23).
    public let hourlyCounts: [HourlyCount]?
    /// All-time event count for this channel.
    public let allTimeTotal: Int

    enum CodingKeys: String, CodingKey {
        case id, name, slug, icon
        case projectID
        case dailyCounts
        case hourlyCounts
        case allTimeTotal = "all_time_total"
    }
}

/// Response of ``StackifoClient/channels(inProject:range:)``.
public struct ProjectChannels: Decodable, Equatable {
    public let projectID: Int
    public let projectName: String
    public let projectSlug: String
    public let range: String
    public let days: Int
    public let from: String
    public let to: String
    public let channels: [ProjectChannel]

    enum CodingKeys: String, CodingKey {
        case projectID = "project_id"
        case projectName = "project_name"
        case projectSlug = "project_slug"
        case range, days, from, to, channels
    }
}

// MARK: - Events

public struct EventChannel: Decodable, Equatable {
    public let id: Int
    public let name: String?
    public let slug: String?
    public let icon: String?
}

/// A logged event. Some fields are only present on certain listings
/// (project/channel context varies by endpoint), so they are optional.
public struct Event: Decodable, Equatable {
    public let id: Int
    public let message: String
    /// Raw timestamp string. Use ``createdDate`` for a parsed `Date`.
    public let created: String
    public let projectID: Int?
    public let projectName: String?
    public let projectSlug: String?
    public let channel: EventChannel?
    /// Flat key/value metadata. Empty when the event has no tags.
    public let tags: [String: String]

    /// The `created` timestamp parsed as a `Date` (see ``StackifoDate``).
    public var createdDate: Date? { created.asStackifoDate }

    enum CodingKeys: String, CodingKey {
        case id, message, created
        case projectID = "project_id"
        case projectName = "project_name"
        case projectSlug = "project_slug"
        case channel, tags
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        message = try c.decode(String.self, forKey: .message)
        created = try c.decode(String.self, forKey: .created)
        projectID = try c.decodeIfPresent(Int.self, forKey: .projectID)
        projectName = try c.decodeIfPresent(String.self, forKey: .projectName)
        projectSlug = try c.decodeIfPresent(String.self, forKey: .projectSlug)
        channel = try c.decodeIfPresent(EventChannel.self, forKey: .channel)
        if let decodedTags = try? c.decodeIfPresent([String: String].self, forKey: .tags),
           let decodedTags {
            tags = decodedTags
        } else {
            tags = [:]
        }
    }
}

/// A page of events. Search endpoints return only `events`; the paginated
/// event endpoints also populate the pagination fields.
public struct EventsPage: Decodable, Equatable {
    public let events: [Event]
    public let limit: Int?
    public let offset: Int?
    public let returned: Int?
    /// Offset for the next page, or `nil` when there are no more events.
    public let nextOffset: Int?
    public let hasMore: Bool?
    public let projectID: Int?
    public let projectName: String?
    public let projectSlug: String?

    enum CodingKeys: String, CodingKey {
        case events, limit, offset, returned
        case nextOffset = "next_offset"
        case hasMore = "has_more"
        case projectID = "project_id"
        case projectName = "project_name"
        case projectSlug = "project_slug"
    }
}

// MARK: - Chart range

/// Time window for ``StackifoClient/channels(inProject:range:)``.
public enum ChartRange: String, CaseIterable, Sendable {
    case today
    case days7 = "7d"
    case days14 = "14d"
    case days30 = "30d"
    case months3 = "3m"
    case months6 = "6m"
    case year1 = "1y"
    case all
}

// MARK: - Internal decode envelopes

struct StatusEnvelope: Decodable { let status: String }
struct ProjectsEnvelope: Decodable { let projects: [Project] }
struct ProjectEnvelope: Decodable { let project: Project }
struct ChannelsEnvelope: Decodable { let channels: [ChannelSummary] }
struct ChannelEnvelope: Decodable { let channel: Channel }
struct DeleteEnvelope: Decodable { let deleted: String? ; let deletedID: Int? }
struct APIErrorBody: Decodable { let error: String? }
