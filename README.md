# StackifoKit

A lightweight, dependency-free Swift client for the [Stackifo](https://api.stackifo.com) event-tracking API. Async/await, fully typed responses, one small file per concern.

- **Platforms:** iOS 15+, macOS 12+, tvOS 15+, watchOS 8+
- **Dependencies:** none (Foundation only)
- **Concurrency:** `async`/`await` throughout

## Installation

### Swift Package Manager (Xcode)

File → Add Package Dependencies… → enter the repository URL, or add it locally via **Add Local…** and point at this folder.

### Package.swift

```swift
dependencies: [
    .package(url: "https://github.com/your-org/StackifoKit.git", from: "1.0.0")
    // or local: .package(path: "../StackifoKit")
],
targets: [
    .target(name: "YourApp", dependencies: ["StackifoKit"])
]
```

## Quick start

```swift
import StackifoKit

// 1. Create a client with your API key
let client = StackifoClient(apiKey: "YOUR_API_KEY")

// 2. Log an event with tags
try await client.log(
    project: "website",
    channel: "signups",
    event: "New signup: jane@example.com",
    tags: ["plan": "pro", "source": "landing"]
)

// 3. Read events (20 per page)
var page = try await client.events()
for event in page.events {
    print(event.created, event.message, event.tags)
}
if let next = page.nextOffset {
    page = try await client.events(offset: next)
}
```

## What's covered

| Area      | Methods |
|-----------|---------|
| Account   | `me()` |
| Projects  | `projects()`, `project(_:)`, `createProject(name:)`, `deleteProject(_:)` |
| Channels  | `channels()`, `channels(inProject:range:)`, `createChannel(project:name:icon:)`, `deleteChannel(_:)` |
| Logging   | `log(project:channel:event:tags:)`, `deleteEvent(id:)` |
| Events    | `events(offset:)`, `events(project:offset:)`, `events(project:channel:offset:)` |
| Search    | `search(project:message:limit:offset:)`, `search(project:tagKey:tagValue:limit:offset:)` |
| Push      | `registerDevice(token:installationID:appVersion:appBuild:environment:platform:)` |

## Examples

### Chart data for a project

```swift
let data = try await client.channels(inProject: "website", range: .days30)
for channel in data.channels {
    let total = channel.allTimeTotal
    let series = channel.dailyCounts ?? []   // .today gives hourlyCounts instead
    print(channel.name, total, series.map(\.count))
}
```

### Search

```swift
let matches = try await client.search(project: "website", message: "signup")
let proUsers = try await client.search(project: "website", tagKey: "plan", tagValue: "pro")
```

### Register for push (in your `AppDelegate`)

```swift
try await client.registerDevice(
    token: deviceTokenHex,
    installationID: installationID,
    appVersion: "1.0.0",
    appBuild: "42",
    environment: .production
)
```

## Timestamps

Events expose `created` as the raw API string and `createdDate` as a parsed `Date`.

> **Note:** the API emits timestamps in **Europe/London** wall-clock time, not UTC. `StackifoKit` parses them in that zone (handling GMT/BST automatically), so `createdDate` is the correct absolute instant on any device. Format it for display using the device's own time zone. See `StackifoDate` for details.

## Error handling

All calls throw `StackifoError`. Convenience classifiers cover the common HTTP statuses:

```swift
do {
    try await client.createProject(name: "Website")
} catch let error as StackifoError {
    if error.isConflict {
        // 409 — a project with that slug already exists
    } else if error.isUnauthorized {
        // 401 — bad or missing API key
    } else {
        print(error.localizedDescription)
    }
}
```

## Testing

```bash
swift test
```

The test suite runs entirely offline — it validates response decoding, DST-aware
timestamp parsing, and error classification against sample payloads.

## License

Private. © Stackifo.
