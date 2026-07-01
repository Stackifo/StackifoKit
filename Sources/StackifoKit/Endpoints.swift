import Foundation

// MARK: - Push environment

public enum PushEnvironment: String, Sendable {
    case development
    case production
}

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

    @discardableResult
    func createProject(name: String) async throws -> Project {
        let env: ProjectEnvelope = try await send("POST", "/v1/projects",
                                                   body: CreateProjectBody(name: name))
        return env.project
    }

    func deleteProject(_ slug: String) async throws {
        let _: DeleteEnvelope = try await request("DELETE", "/v1/projects/\(slug)")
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

    @discardableResult
    func createChannel(project: String, name: String, icon: String? = nil) async throws -> Channel {
        let env: ChannelEnvelope = try await send(
            "POST", "/v1/channels",
            body: CreateChannelBody(project: project, name: name, icon: icon)
        )
        return env.channel
    }

    func deleteChannel(_ slug: String) async throws {
        let _: DeleteEnvelope = try await request("DELETE", "/v1/channels/\(slug)")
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

    /// Delete an event by ID. Returns the deleted ID.
    @discardableResult
    func deleteEvent(id: Int) async throws -> Int {
        let env: DeleteEnvelope = try await request("DELETE", "/v1/log/\(id)")
        return env.deletedID ?? id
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

    // MARK: Search

    /// Search event messages within a project (words are ANDed).
    func search(project: String,
                message query: String,
                limit: Int = 50,
                offset: Int = 0) async throws -> [Event] {
        let items = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ]
        let page: EventsPage = try await request("GET", "/v1/projects/\(project)/search", query: items)
        return page.events
    }

    /// Find events in a project carrying an exact tag key/value pair.
    func search(project: String,
                tagKey: String,
                tagValue: String,
                limit: Int = 50,
                offset: Int = 0) async throws -> [Event] {
        let items = [
            URLQueryItem(name: "key", value: tagKey),
            URLQueryItem(name: "value", value: tagValue),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ]
        let page: EventsPage = try await request("GET", "/v1/projects/\(project)/tag", query: items)
        return page.events
    }

    // MARK: Push devices

    /// Register (or refresh) an APNs device token for push notifications.
    func registerDevice(token: String,
                        installationID: String,
                        appVersion: String,
                        appBuild: String,
                        environment: PushEnvironment,
                        platform: String = "ios") async throws {
        let body = DeviceBody(platform: platform, token: token, installationID: installationID,
                              appVersion: appVersion, appBuild: appBuild,
                              environment: environment.rawValue)
        let _: StatusEnvelope = try await send("POST", "/v1/push/device", body: body)
    }
}

// MARK: - Request bodies (internal)

struct CreateProjectBody: Encodable {
    let name: String
}

struct CreateChannelBody: Encodable {
    let project: String
    let name: String
    let icon: String?
}

struct LogBody: Encodable {
    let project: String
    let channel: String
    let event: String
    let tags: [String: String]?
}

struct DeviceBody: Encodable {
    let platform: String
    let token: String
    let installationID: String
    let appVersion: String
    let appBuild: String
    let environment: String

    enum CodingKeys: String, CodingKey {
        case platform, token
        case installationID = "installation_id"
        case appVersion = "app_version"
        case appBuild = "app_build"
        case environment
    }
}
