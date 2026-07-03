import Foundation

// MARK: - Endpoint methods

public extension StackifoClient {

    // MARK: Account

    /// The authenticated account: projects, channels and current-month usage.
    func me() async throws -> Account {
        try await request("GET", "/v1/user")
    }

    // MARK: Projects

    func projects() async throws -> [Project] {
        let env: ProjectsEnvelope = try await request("GET", "/v1/projects")
        return env.projects
    }

    func project(_ slug: String) async throws -> Project {
        let env: ProjectEnvelope = try await request("GET", "/v1/projects/\(slug)")
        return env.project
    }

    // MARK: Channels

    /// Every channel across all projects.
    func channels() async throws -> [ChannelSummary] {
        let env: ChannelsEnvelope = try await request("GET", "/v1/channels")
        return env.channels
    }

    /// Channels in one project, each with a chart series and all-time total.
    func channels(inProject slug: String,
                  range: ChartRange = .days14) async throws -> ProjectChannels {
        try await request("GET", "/v1/channels/\(slug)",
                          query: [URLQueryItem(name: "range", value: range.rawValue)])
    }

    // MARK: Logging events

    /// Log an event against a project + channel, optionally with tags.
    func log(project: String,
             channel: String,
             event: String,
             tags: [String: String] = [:]) async throws {
        let body = LogBody(project: project, channel: channel, event: event,
                           tags: tags.isEmpty ? nil : tags)
        let _: StatusEnvelope = try await send("POST", "/v1/log", body: body)
    }

    // MARK: Reading events

    /// Recent events across all projects (20 per page).
    func events(offset: Int = 0) async throws -> EventsPage {
        try await request("GET", "/v1/events", query: offsetQuery(offset))
    }

    /// Recent events in a project (20 per page).
    func events(project slug: String, offset: Int = 0) async throws -> EventsPage {
        try await request("GET", "/v1/events/\(slug)", query: offsetQuery(offset))
    }

    /// Recent events in a channel within a project (20 per page).
    func events(project: String, channel: String, offset: Int = 0) async throws -> EventsPage {
        try await request("GET", "/v1/events/\(project)/\(channel)", query: offsetQuery(offset))
    }
}

// MARK: - Request bodies (internal)

struct LogBody: Encodable {
    let project: String
    let channel: String
    let event: String
    let tags: [String: String]?
}
