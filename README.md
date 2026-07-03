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
| Projects  | `projects()`, `project(_:)` |
| Channels  | `channels()`, `channels(inProject:range:)` |
| Logging   | `log(project:channel:event:tags:)` |
| Events    | `events(offset:)`, `events(project:offset:)`, `events(project:channel:offset:)` |

StackifoKit is intentionally read-and-log only: creating or deleting projects,
channels, and events is done in the [Stackifo dashboard](https://app.stackifo.com).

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

## Timestamps

Events expose `created` as the raw API string and `createdDate` as a parsed `Date`.

> **Note:** the API emits timestamps in **Europe/London** wall-clock time, not UTC. `StackifoKit` parses them in that zone (handling GMT/BST automatically), so `createdDate` is the correct absolute instant on any device. Format it for display using the device's own time zone. See `StackifoDate` for details.

## Error handling

All calls throw `StackifoError`. Convenience classifiers cover the common HTTP statuses:

```swift
do {
    try await client.log(project: "website", channel: "signups", event: "New signup")
} catch let error as StackifoError {
    if error.isUnauthorized {
        // 401 — bad or missing API key
    } else if error.isRateLimited {
        // 429 — over quota or rate limited, back off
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
