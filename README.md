# http-router

Use this package to route HTTP requests to a domain's calls and to answer them.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/http-router", branch: "main")`
- `.product(name: "HTTP Router", package: "http-router")`
- `.product(name: "HTTP Router Reply", package: "http-router")`
- `.product(name: "HTTP Router JSON", package: "http-router")`, which needs `traits: ["JSON"]` on the `.package` line
- `.product(name: "HTTP Router XML", package: "http-router")`, which needs `traits: ["XML"]` on the `.package` line
- `.product(name: "HTTP Router Foundation Integration", package: "http-router")`
- `.product(name: "HTTP Router Form", package: "http-router")`, which needs `traits: ["Form"]` on the `.package` line
- `.product(name: "HTTP Router Multipart", package: "http-router")`, which needs `traits: ["Multipart"]` on the `.package` line
- `.product(name: "HTTP Router Arguments", package: "http-router")`, which needs `traits: ["Arguments", "Form", "JSON"]` on the `.package` line
- `.product(name: "HTTP Router Interface", package: "http-router")`, which needs `traits: ["Interface"]` on the `.package` line
- `.product(name: "HTTP Router Stream", package: "http-router")`, which needs `traits: ["Stream", "Interface", "JSON"]` on the `.package` line
- `.product(name: "HTTP Router Sitemap", package: "http-router")`, which needs `traits: ["Sitemap"]` on the `.package` line
- `.product(name: "HTTP Router Sealed", package: "http-router")`, which needs `traits: ["Sealed"]` on the `.package` line
- `.product(name: "HTTP Router Dependency", package: "http-router")`, which needs `traits: ["Dependency"]` on the `.package` line

## Products

- `HTTP Router` (library)
- `HTTP Router Reply` (library)
- `HTTP Router JSON` (library)
- `HTTP Router XML` (library)
- `HTTP Router Foundation Integration` (library)
- `HTTP Router Form` (library)
- `HTTP Router Multipart` (library)
- `HTTP Router Arguments` (library), the headers, the upload and the reply of a call as JSON, for a tool or a command line
- `HTTP Router Interface` (library)
- `HTTP Router Stream` (library), a reply read part by part
- `HTTP Router Sitemap` (library)
- `HTTP Router Sealed` (library)
- `HTTP Router Dependency` (library)

## Traits

- `JSON`
- `XML`
- `Foundation`
- `Either`
- `Form`
- `Multipart`
- `Arguments`
- `Interface`
- `Stream`
- `AmazonEventStream`
- `Sitemap`
- `Sealed`
- `Dependency`
- `Bearer`
- `Time`
- `Cookie`

## Another host

`HTTP.Target.Origin("https://files.example.com")` at the end of a route sends that operation to a host of its own. `HTTP.Target.Prefix("stream-")` puts text before the host of the client's own origin, whatever that is; a name in braces is a header the request holds, so `HTTP.Target.Prefix("{x-account}.")` puts the account there. A value that is not one label of a host name is refused, and nothing is sent. The request then has the target `//stream-/events`, a reference without a scheme, which `origin` of `http-client` completes.

Where an operation belongs to another host, `HTTP.Target.Host("{x-route}.other.{region}.example.com", from: "api.{region}.example.com")` names it: `origin` of `http-client` reads the names the two share, here the region, from the client's own host, and puts the call there; a header of the request fills the others, under the same rule.

An operation whose whole address an earlier reply gave, on a host nobody knows before, states `HTTP.Target.Address()` in its route: the address, an ``IETF.RFC.`3986`.URI`` with the scheme `http` or `https` and a host, is an argument of the call, and the request goes there, whatever the client's origin is. Such an operation also states `static var isAddressed: Bool { true }`, with which the call asks its transport for `addressed(_:)`, what may be sent to that address. `HTTP.Client` of `http-client` sends its own key only to its own origin. Any other transport gives itself by default, so a transport that adds a key of its own overrides it.

## Streamed replies

An operation whose reply arrives in parts conforms to `HTTP.Streaming` and says how the parts stand in it: as server-sent events (`.events`; `.named` where the event's name is a member of the part, beside its data as JSON; or `.text`, the same with the data as the text it is) as lines of JSON (`.lines`), or as the messages of an Amazon event stream (`.messages`, with the trait `AmazonEventStream` beside those of the product), and what ends it: a word, a part with a given property, or the vendor closing the connection. Under `.named` and `.text` an event without data is no part, and ends the stream where `.part("event", …)` names it.

```swift
extension Radio.API.Play: HTTP.Streaming {
    typealias Part = Radio.Beat

    static var route: HTTP.Route<Input> {
        .post
        "play"
        HTTP.Body.json(Radio.Request.self, marking: "stream", as: true)
    }

    static var stream: HTTP.Reply.Stream { .init(.events, end: .word("[DONE]")) }
}

for try await beat in try await radio.play(request) { print(beat.note) }
```

The call sends the request once, and a refusal throws from the call. While the parts are read, a stream that stops before its end throws `unreachable(HTTP.Reply.Stream.Cut())`, and a part that does not parse throws `unreadable`. An event named `error`, and a part with a member `error`, throws what the failure type makes of it in `interrupted(by:)`: by default its refusal, read as if the reply had status 500. A failure read by `HTTP.Reply.Refused` is the failure itself, whatever status it states. Nothing connects again by itself.

An operation whose streamed reply also says something in its status or its headers conforms to `HTTP.Headed` in place of `HTTP.Streaming`, and states `static var headers`, the coder of those headers (`HTTP.Header.reply(_:)`, or `HTTP.Reply.Nothing()` where the status alone counts). The call gives an `HTTP.Reply.Message`: its `status` and `headers` are there before the first part, and its `body` is the stream.

In an Amazon event stream each message is a part: an object with one member, named for the event. `.messages` takes, by event, a `Layout` that says which member is the payload (`.bytes`, `.text` or `.value`) and which members are headers; an event it does not name is its whole payload. `.part("event", ["End"])` names the last event. An `exception` and an `error` message throw `interrupted(by:)` with a reply of status 500 whose header `x-amzn-errortype` holds the name, and a wrong checksum throws `unreadable`. The parts are read as JSON, or as XML where the operation states `static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(Part.markup) }`, with the trait `XML`.

The answering side sends the same parts as they come. `HTTP.answer(streaming:with:)`, and its forms that admit a bearer first, give an `HTTP.Router.Answer`: on the left the whole response of an operation that does not stream, or of a refusal, with its status; on the right the status and the headers of a streamed one, with its parts as an `Async.Sequence.Witness` of bytes. `HTTP.Server.Answer` of `http-server` is made from it:

```swift
HTTP.Server.Responder { request in
    HTTP.Server.Answer(await HTTP.answer(streaming: request, with: radio))
}
```

Each part is made when the reader asks for it, and a reader that goes away cancels the stream. A failure once the stream was given is an event named `error` in the stream, also where no part came before it, since the status has then been sent. `HTTP.answer(_:with:)` gives the same answer as one response, so it waits for the end of the stream: use it for a stream that ends.

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### HTTP_Router

- `HTTP.Bearer` (struct)
- `HTTP.Bearer.Body` (typealias)
- `HTTP.Bearer.Buffer` (typealias)
- `HTTP.Bearer.Failure` (typealias)
- `HTTP.Bearer.Input` (typealias)
- `HTTP.Bearer.Output` (typealias)
- `HTTP.Body` (enum)
- `HTTP.Body.Bytes` (struct)
- `HTTP.Body.Bytes.Body` (typealias)
- `HTTP.Body.Bytes.Buffer` (typealias)
- `HTTP.Body.Bytes.Failure` (typealias)
- `HTTP.Body.Bytes.Input` (typealias)
- `HTTP.Body.Bytes.Output` (typealias)
- `HTTP.Body.Coded` (struct)
- `HTTP.Body.Coded.Body` (typealias)
- `HTTP.Body.Coded.Buffer` (typealias)
- `HTTP.Body.Coded.Failure` (typealias)
- `HTTP.Body.Coded.Input` (typealias)
- `HTTP.Body.Coded.Output` (typealias)
- `HTTP.Body.Coder` (enum)
- `HTTP.Body.Coder.Protocol` (protocol)
- `HTTP.Body.Octets` (struct)
- `HTTP.Body.Octets.Body` (typealias)
- `HTTP.Body.Octets.Buffer` (typealias)
- `HTTP.Body.Octets.Failure` (typealias)
- `HTTP.Body.Octets.Input` (typealias)
- `HTTP.Body.Octets.Output` (typealias)
- `HTTP.Body.Media` (struct)
- `HTTP.Body.Media.Coder` (struct)
- `HTTP.Body.Media.Coder.Body` (typealias)
- `HTTP.Body.Media.Coder.Buffer` (typealias)
- `HTTP.Body.Media.Coder.Failure` (typealias)
- `HTTP.Body.Media.Coder.Input` (typealias)
- `HTTP.Body.Media.Coder.Output` (typealias)
- `HTTP.Content` (struct)
- `HTTP.Content.Buffer` (typealias)
- `HTTP.Content.Failure` (typealias)
- `HTTP.Content.Input` (typealias)
- `HTTP.Content.Output` (typealias)
- `HTTP.Cookie` (enum)
- `HTTP.Cookie.Field` (struct)
- `HTTP.Cookie.Field.Body` (typealias)
- `HTTP.Cookie.Field.Buffer` (typealias)
- `HTTP.Cookie.Field.Failure` (typealias)
- `HTTP.Cookie.Field.Input` (typealias)
- `HTTP.Cookie.Field.Output` (typealias)
- `HTTP.Cookie.Set` (struct)
- `HTTP.Cookie.Set.Body` (typealias)
- `HTTP.Cookie.Set.Buffer` (typealias)
- `HTTP.Cookie.Set.Failure` (typealias)
- `HTTP.Cookie.Set.Input` (typealias)
- `HTTP.Cookie.Set.Output` (typealias)
- `HTTP.Header` (enum)
- `HTTP.Header.Exact` (struct)
- `HTTP.Header.Exact.Body` (typealias)
- `HTTP.Header.Exact.Buffer` (typealias)
- `HTTP.Header.Exact.Failure` (typealias)
- `HTTP.Header.Exact.Input` (typealias)
- `HTTP.Header.Exact.Output` (typealias)
- `HTTP.Header.Field` (struct)
- `HTTP.Header.Field.Body` (typealias)
- `HTTP.Header.Field.Buffer` (typealias)
- `HTTP.Header.Field.Failure` (typealias)
- `HTTP.Header.Field.Input` (typealias)
- `HTTP.Header.Field.Optional` (struct)
- `HTTP.Header.Field.Optional.Body` (typealias)
- `HTTP.Header.Field.Optional.Buffer` (typealias)
- `HTTP.Header.Field.Optional.Failure` (typealias)
- `HTTP.Header.Field.Optional.Input` (typealias)
- `HTTP.Header.Field.Optional.Output` (typealias)
- `HTTP.Header.Field.Output` (typealias)
- `HTTP.Header.Fields` (struct)
- `HTTP.Header.Fields.Body` (typealias)
- `HTTP.Header.Fields.Buffer` (typealias)
- `HTTP.Header.Fields.Failure` (typealias)
- `HTTP.Header.Fields.Input` (typealias)
- `HTTP.Header.Fields.Output` (typealias)
- `HTTP.Query` (enum)
- `HTTP.Query.Field` (struct)
- `HTTP.Query.Field.Body` (typealias)
- `HTTP.Query.Field.Buffer` (typealias)
- `HTTP.Query.Field.Failure` (typealias)
- `HTTP.Query.Field.Input` (typealias)
- `HTTP.Query.Field.Optional` (struct)
- `HTTP.Query.Field.Optional.Body` (typealias)
- `HTTP.Query.Field.Optional.Buffer` (typealias)
- `HTTP.Query.Field.Optional.Failure` (typealias)
- `HTTP.Query.Field.Optional.Input` (typealias)
- `HTTP.Query.Field.Optional.Output` (typealias)
- `HTTP.Query.Field.Output` (typealias)
- `HTTP.Query.Pair` (struct)
- `HTTP.Query.Pair.Body` (typealias)
- `HTTP.Query.Pair.Buffer` (typealias)
- `HTTP.Query.Pair.Failure` (typealias)
- `HTTP.Query.Pair.Input` (typealias)
- `HTTP.Query.Pair.Output` (typealias)
- `HTTP.Query.Pairs` (struct)
- `HTTP.Query.Pairs.Body` (typealias)
- `HTTP.Query.Pairs.Buffer` (typealias)
- `HTTP.Query.Pairs.Failure` (typealias)
- `HTTP.Query.Pairs.Input` (typealias)
- `HTTP.Query.Pairs.Output` (typealias)
- `HTTP.Routable` (protocol)
- `HTTP.Router` (enum)
- `HTTP.Router.Builder` (struct)
- `HTTP.Router.Error` (enum)
- `HTTP.Router.Heads` (struct)
- `HTTP.Router.Heads.Body` (typealias)
- `HTTP.Router.Heads.Buffer` (typealias)
- `HTTP.Router.Heads.Failure` (typealias)
- `HTTP.Router.Heads.Input` (typealias)
- `HTTP.Router.Heads.Output` (typealias)
- `HTTP.Router.Protocol` (typealias)
- `HTTP.Router.Request` (typealias)
- `HTTP.Router.Response` (typealias)
- `HTTP.Router.Shared` (struct)
- `HTTP.Router.Shared.Body` (typealias)
- `HTTP.Router.Shared.Buffer` (typealias)
- `HTTP.Router.Shared.Failure` (typealias)
- `HTTP.Router.Shared.Input` (typealias)
- `HTTP.Router.Shared.Output` (typealias)
- `HTTP.Segment` (struct)
- `HTTP.Segment.Body` (typealias)
- `HTTP.Segment.Buffer` (typealias)
- `HTTP.Segment.End` (struct)
- `HTTP.Segment.End.Body` (typealias)
- `HTTP.Segment.End.Buffer` (typealias)
- `HTTP.Segment.End.Failure` (typealias)
- `HTTP.Segment.End.Input` (typealias)
- `HTTP.Segment.End.Output` (typealias)
- `HTTP.Segment.Failure` (typealias)
- `HTTP.Segment.Input` (typealias)
- `HTTP.Segment.Output` (typealias)
- `HTTP.Segment.Value` (struct)
- `HTTP.Segment.Value.Body` (typealias)
- `HTTP.Segment.Value.Buffer` (typealias)
- `HTTP.Segment.Value.Failure` (typealias)
- `HTTP.Segment.Value.Input` (typealias)
- `HTTP.Segment.Value.Output` (typealias)
- `HTTP.Segments` (struct)
- `HTTP.Segments.Body` (typealias)
- `HTTP.Segments.Buffer` (typealias)
- `HTTP.Segments.Failure` (typealias)
- `HTTP.Segments.Input` (typealias)
- `HTTP.Segments.Output` (typealias)
- `HTTP.Segments.Path` (struct)
- `HTTP.Segments.Path.Body` (typealias)
- `HTTP.Segments.Path.Buffer` (typealias)
- `HTTP.Segments.Path.Failure` (typealias)
- `HTTP.Segments.Path.Input` (typealias)
- `HTTP.Segments.Path.Output` (typealias)
- `HTTP.Segments.Remaining` (struct)
- `HTTP.Segments.Remaining.Body` (typealias)
- `HTTP.Segments.Remaining.Buffer` (typealias)
- `HTTP.Segments.Remaining.Failure` (typealias)
- `HTTP.Segments.Remaining.Input` (typealias)
- `HTTP.Segments.Remaining.Output` (typealias)
- `HTTP.Segments.Value` (struct)
- `HTTP.Segments.Value.Body` (typealias)
- `HTTP.Segments.Value.Buffer` (typealias)
- `HTTP.Segments.Value.Failure` (typealias)
- `HTTP.Segments.Value.Input` (typealias)
- `HTTP.Segments.Value.Output` (typealias)
- `IETF.RFC.9110.Message.Protocol` (protocol)
- `IETF.RFC.9110.Method.Exact` (struct)
- `IETF.RFC.9110.Method.Exact.Body` (typealias)
- `IETF.RFC.9110.Method.Exact.Buffer` (typealias)
- `IETF.RFC.9110.Method.Exact.Failure` (typealias)
- `IETF.RFC.9110.Method.Exact.Input` (typealias)
- `IETF.RFC.9110.Method.Exact.Output` (typealias)
- `IETF.RFC.9110.Target.Exact` (struct)
- `IETF.RFC.9110.Target.Exact.Body` (typealias)
- `IETF.RFC.9110.Target.Exact.Buffer` (typealias)
- `IETF.RFC.9110.Target.Exact.Failure` (typealias)
- `IETF.RFC.9110.Target.Exact.Input` (typealias)
- `IETF.RFC.9110.Target.Exact.Output` (typealias)
- `IETF.RFC.9110.Target.Host` (struct)
- `IETF.RFC.9110.Target.Host.Body` (typealias)
- `IETF.RFC.9110.Target.Host.Buffer` (typealias)
- `IETF.RFC.9110.Target.Host.Failure` (typealias)
- `IETF.RFC.9110.Target.Host.Input` (typealias)
- `IETF.RFC.9110.Target.Host.Output` (typealias)
- `IETF.RFC.9110.Target.Prefix` (struct)
- `IETF.RFC.9110.Target.Prefix.Body` (typealias)
- `IETF.RFC.9110.Target.Prefix.Buffer` (typealias)
- `IETF.RFC.9110.Target.Prefix.Failure` (typealias)
- `IETF.RFC.9110.Target.Prefix.Input` (typealias)
- `IETF.RFC.9110.Target.Prefix.Output` (typealias)
- `IETF.RFC.9110.Target.Rest` (struct)
- `IETF.RFC.9110.Target.Rest.Body` (typealias)
- `IETF.RFC.9110.Target.Rest.Buffer` (typealias)
- `IETF.RFC.9110.Target.Rest.Failure` (typealias)
- `IETF.RFC.9110.Target.Rest.Input` (typealias)
- `IETF.RFC.9110.Target.Rest.Output` (typealias)
- `IETF.RFC.9110.Target.Value` (struct)
- `IETF.RFC.9110.Target.Value.Body` (typealias)
- `IETF.RFC.9110.Target.Value.Buffer` (typealias)
- `IETF.RFC.9110.Target.Value.Failure` (typealias)
- `IETF.RFC.9110.Target.Value.Input` (typealias)
- `IETF.RFC.9110.Target.Value.Output` (typealias)

### HTTP_Router_Form

- `HTTP.Body.Form` (struct)
- `HTTP.Body.Form.Body` (typealias)
- `HTTP.Body.Form.Buffer` (typealias)
- `HTTP.Body.Form.Failure` (typealias)
- `HTTP.Body.Form.Input` (typealias)
- `HTTP.Body.Form.Output` (typealias)
- `HTTP.Body.Marked` (struct)
- `HTTP.Body.Marked.Body` (typealias)
- `HTTP.Body.Marked.Buffer` (typealias)
- `HTTP.Body.Marked.Failure` (typealias)
- `HTTP.Body.Marked.Input` (typealias)
- `HTTP.Body.Marked.Output` (typealias)
- `HTTP.Header.Form` (struct)
- `HTTP.Header.Form.Body` (typealias)
- `HTTP.Header.Form.Buffer` (typealias)
- `HTTP.Header.Form.Failure` (typealias)
- `HTTP.Header.Form.Input` (typealias)
- `HTTP.Header.Form.Output` (typealias)
- `HTTP.Header.Record` (protocol)
- `HTTP.Query.Form` (struct)
- `HTTP.Query.Form.Body` (typealias)
- `HTTP.Query.Form.Buffer` (typealias)
- `HTTP.Query.Form.Failure` (typealias)
- `HTTP.Query.Form.Input` (typealias)
- `HTTP.Query.Form.Output` (typealias)
- `HTTP.Segment.Form` (struct)
- `HTTP.Segment.Form.Body` (typealias)
- `HTTP.Segment.Form.Buffer` (typealias)
- `HTTP.Segment.Form.Failure` (typealias)
- `HTTP.Segment.Form.Input` (typealias)
- `HTTP.Segment.Form.Output` (typealias)
- `HTTP.Segments.Template` (struct)
- `HTTP.Segments.Template.Part` (enum)

### HTTP_Router_Foundation_Integration

- `HTTP.Body.Foundation` (enum)
- `HTTP.Body.Foundation.JSON` (struct)
- `HTTP.Body.Foundation.JSON.Body` (typealias)
- `HTTP.Body.Foundation.JSON.Buffer` (typealias)
- `HTTP.Body.Foundation.JSON.Failure` (typealias)
- `HTTP.Body.Foundation.JSON.Input` (typealias)
- `HTTP.Body.Foundation.JSON.Output` (typealias)

### HTTP_Router_Interface

- `HTTP.Acknowledged` (protocol)
- `HTTP.Answered` (protocol)
- `HTTP.Failure` (protocol)
- `HTTP.Interface` (protocol)
- `HTTP.Law` (enum)
- `HTTP.Members` (protocol)
- `HTTP.Operation` (protocol)
- `HTTP.Operations` (protocol)
- `HTTP.Reply.Answer` (struct)
- `HTTP.Reply.Answer.Body` (typealias)
- `HTTP.Reply.Answer.Buffer` (typealias)
- `HTTP.Reply.Answer.Failure` (typealias)
- `HTTP.Reply.Answer.Input` (typealias)
- `HTTP.Reply.Answer.Output` (typealias)
- `HTTP.Reply.Coded` (protocol)
- `HTTP.Reply.Ignored` (struct)
- `HTTP.Reply.Ignored.Body` (typealias)
- `HTTP.Reply.Ignored.Buffer` (typealias)
- `HTTP.Reply.Ignored.Failure` (typealias)
- `HTTP.Reply.Ignored.Input` (typealias)
- `HTTP.Reply.Ignored.Output` (typealias)
- `HTTP.Route` (struct)
- `HTTP.Route.Body` (typealias)
- `HTTP.Route.Buffer` (typealias)
- `HTTP.Route.Builder` (enum)
- `HTTP.Route.Builder.Appending` (struct)
- `HTTP.Route.Builder.Appending.Body` (typealias)
- `HTTP.Route.Builder.Appending.Buffer` (typealias)
- `HTTP.Route.Builder.Appending.Failure` (typealias)
- `HTTP.Route.Builder.Appending.Input` (typealias)
- `HTTP.Route.Builder.Appending.Output` (typealias)
- `HTTP.Route.Builder.Following` (struct)
- `HTTP.Route.Builder.Following.Body` (typealias)
- `HTTP.Route.Builder.Following.Buffer` (typealias)
- `HTTP.Route.Builder.Following.Failure` (typealias)
- `HTTP.Route.Builder.Following.Input` (typealias)
- `HTTP.Route.Builder.Following.Output` (typealias)
- `HTTP.Route.Builder.Leading` (struct)
- `HTTP.Route.Builder.Leading.Body` (typealias)
- `HTTP.Route.Builder.Leading.Buffer` (typealias)
- `HTTP.Route.Builder.Leading.Failure` (typealias)
- `HTTP.Route.Builder.Leading.Input` (typealias)
- `HTTP.Route.Builder.Leading.Output` (typealias)
- `HTTP.Route.Failure` (typealias)
- `HTTP.Route.Input` (typealias)
- `HTTP.Route.Output` (typealias)
- `HTTP.Routed` (protocol)
- `HTTP.Router.Calls` (struct)
- `HTTP.Router.Calls.Body` (typealias)
- `HTTP.Router.Calls.Buffer` (typealias)
- `HTTP.Router.Calls.Failure` (typealias)
- `HTTP.Router.Calls.Input` (typealias)
- `HTTP.Router.Calls.Output` (typealias)
- `HTTP.Router.Members` (protocol)
- `HTTP.Router.Operations` (protocol)
- `HTTP.Sending` (struct)
- `HTTP.Sending.Chunks` (typealias)
- `HTTP.Sending.Whole` (struct)
- `HTTP.Sending.Whole.AsyncIterator` (typealias)
- `HTTP.Sending.Whole.Element` (typealias)
- `HTTP.Sending.Whole.Failure` (typealias)
- `HTTP.Sending.Whole.Iterator` (struct)
- `HTTP.Streamed` (protocol)
- `HTTP.Transport` (protocol)

### HTTP_Router_JSON

- `HTTP.Body.JSON` (struct)
- `HTTP.Body.JSON.Body` (typealias)
- `HTTP.Body.JSON.Buffer` (typealias)
- `HTTP.Body.JSON.Failure` (typealias)
- `HTTP.Body.JSON.Input` (typealias)
- `HTTP.Body.JSON.Output` (typealias)
- `HTTP.Body.JSON.Marked` (struct)
- `HTTP.Body.JSON.Marked.Body` (typealias)
- `HTTP.Body.JSON.Marked.Buffer` (typealias)
- `HTTP.Body.JSON.Marked.Failure` (typealias)
- `HTTP.Body.JSON.Marked.Input` (typealias)
- `HTTP.Body.JSON.Marked.Output` (typealias)
- `HTTP.Reply.JSON` (struct)
- `HTTP.Reply.JSON.Body` (typealias)
- `HTTP.Reply.JSON.Buffer` (typealias)
- `HTTP.Reply.JSON.Failure` (typealias)
- `HTTP.Reply.JSON.Input` (typealias)
- `HTTP.Reply.JSON.Output` (typealias)
- `HTTP.Reply.Refused` (struct)
- `HTTP.Reply.Refused.Body` (typealias)
- `HTTP.Reply.Refused.Buffer` (typealias)
- `HTTP.Reply.Refused.Failure` (typealias)
- `HTTP.Reply.Refused.Input` (typealias)
- `HTTP.Reply.Refused.Output` (typealias)
- `HTTP.Reply.Stated` (struct)
- `HTTP.Reply.Stated.Buffer` (typealias)
- `HTTP.Reply.Stated.Failure` (typealias)
- `HTTP.Reply.Stated.Input` (typealias)
- `HTTP.Reply.Stated.Output` (typealias)

### HTTP_Router_Stream

- `HTTP.Reply.Stream` (struct)
- `HTTP.Reply.Stream.Cut` (struct)
- `HTTP.Reply.Stream.End` (enum)
- `HTTP.Reply.Stream.Framing` (enum)
- `HTTP.Reply.Stream.Layout` (struct)
- `HTTP.Reply.Stream.Layout.Payload` (enum)
- `HTTP.Reply.Stream.Parts` (struct)
- `HTTP.Stream` (typealias)
- `HTTP.Headed` (protocol)
- `HTTP.Streaming` (protocol)

### HTTP_Router_Multipart

- `HTTP.Body.Multipart` (struct)
- `HTTP.Body.Multipart.Body` (typealias)
- `HTTP.Body.Multipart.Buffer` (typealias)
- `HTTP.Body.Multipart.Error` (enum)
- `HTTP.Body.Multipart.Failure` (typealias)
- `HTTP.Body.Multipart.Form` (struct)
- `HTTP.Body.Multipart.Form.Body` (typealias)
- `HTTP.Body.Multipart.Form.Buffer` (typealias)
- `HTTP.Body.Multipart.Form.Failure` (typealias)
- `HTTP.Body.Multipart.Form.Input` (typealias)
- `HTTP.Body.Multipart.Form.Output` (typealias)
- `HTTP.Body.Multipart.Input` (typealias)
- `HTTP.Body.Multipart.Output` (typealias)

### HTTP_Router_Reply

- `HTTP.Reply` (enum)
- `HTTP.Reply.Anchored` (struct)
- `HTTP.Reply.Anchored.Buffer` (typealias)
- `HTTP.Reply.Anchored.Failure` (typealias)
- `HTTP.Reply.Anchored.Input` (typealias)
- `HTTP.Reply.Anchored.Output` (typealias)
- `HTTP.Reply.Builder` (struct)
- `HTTP.Reply.Carried` (struct)
- `HTTP.Reply.Carried.Buffer` (typealias)
- `HTTP.Reply.Carried.Failure` (typealias)
- `HTTP.Reply.Carried.Input` (typealias)
- `HTTP.Reply.Carried.Output` (typealias)
- `HTTP.Reply.Cases` (struct)
- `HTTP.Reply.Cases.Body` (typealias)
- `HTTP.Reply.Cases.Buffer` (typealias)
- `HTTP.Reply.Cases.Failure` (typealias)
- `HTTP.Reply.Cases.Input` (typealias)
- `HTTP.Reply.Cases.Output` (typealias)
- `HTTP.Reply.Empty` (struct)
- `HTTP.Reply.Empty.Buffer` (typealias)
- `HTTP.Reply.Empty.Failure` (typealias)
- `HTTP.Reply.Empty.Input` (typealias)
- `HTTP.Reply.Empty.Output` (typealias)
- `HTTP.Reply.Message` (struct)
- `HTTP.Reply.Nothing` (struct)
- `HTTP.Reply.Nothing.Body` (typealias)
- `HTTP.Reply.Nothing.Buffer` (typealias)
- `HTTP.Reply.Nothing.Failure` (typealias)
- `HTTP.Reply.Nothing.Input` (typealias)
- `HTTP.Reply.Nothing.Output` (typealias)
- `HTTP.Reply.Optional` (struct)
- `HTTP.Reply.Optional.Buffer` (typealias)
- `HTTP.Reply.Optional.Failure` (typealias)
- `HTTP.Reply.Optional.Input` (typealias)
- `HTTP.Reply.Optional.Output` (typealias)
- `HTTP.Reply.Pair` (struct)
- `HTTP.Reply.Pair.Buffer` (typealias)
- `HTTP.Reply.Pair.Failure` (typealias)
- `HTTP.Reply.Pair.Input` (typealias)
- `HTTP.Reply.Pair.Output` (typealias)
- `HTTP.Reply.Parts` (struct)
- `HTTP.Reply.Parts.Body` (typealias)
- `HTTP.Reply.Parts.Buffer` (typealias)
- `HTTP.Reply.Parts.Failure` (typealias)
- `HTTP.Reply.Parts.Input` (typealias)
- `HTTP.Reply.Parts.Output` (typealias)
- `HTTP.Reply.Redirect` (struct)
- `HTTP.Reply.Redirect.Buffer` (typealias)
- `HTTP.Reply.Redirect.Failure` (typealias)
- `HTTP.Reply.Redirect.Input` (typealias)
- `HTTP.Reply.Redirect.Output` (typealias)
- `HTTP.Reply.Refusal` (struct)
- `HTTP.Reply.Refusal.Buffer` (typealias)
- `HTTP.Reply.Refusal.Failure` (typealias)
- `HTTP.Reply.Refusal.Input` (typealias)
- `HTTP.Reply.Refusal.Output` (typealias)
- `HTTP.Reply.Status` (struct)
- `HTTP.Reply.Status.Buffer` (typealias)
- `HTTP.Reply.Status.Failure` (typealias)
- `HTTP.Reply.Status.Input` (typealias)
- `HTTP.Reply.Status.Output` (typealias)
- `HTTP.Reply.Statuses` (struct)
- `HTTP.Reply.Statuses.Buffer` (typealias)
- `HTTP.Reply.Statuses.Failure` (typealias)
- `HTTP.Reply.Statuses.Input` (typealias)
- `HTTP.Reply.Statuses.Output` (typealias)
- `HTTP.Reply.Success` (struct)
- `HTTP.Reply.Success.Buffer` (typealias)
- `HTTP.Reply.Success.Failure` (typealias)
- `HTTP.Reply.Success.Input` (typealias)
- `HTTP.Reply.Success.Output` (typealias)

### HTTP_Router_Sealed

- `HTTP.Body.Sealed` (struct)
- `HTTP.Body.Sealed.Body` (typealias)
- `HTTP.Body.Sealed.Buffer` (typealias)
- `HTTP.Body.Sealed.Error` (enum)
- `HTTP.Body.Sealed.Failure` (typealias)
- `HTTP.Body.Sealed.Input` (typealias)
- `HTTP.Body.Sealed.Output` (typealias)
- `HTTP.Cookie.Sealing` (struct)

### HTTP_Router_Sitemap

- `HTTP.Sitemap` (enum)
- `HTTP.Sitemap.Entry` (struct)
- `HTTP.Sitemap.Error` (enum)

### HTTP_Router_XML

- `HTTP.Body.XML` (struct)
- `HTTP.Body.XML.Body` (typealias)
- `HTTP.Body.XML.Buffer` (typealias)
- `HTTP.Body.XML.Failure` (typealias)
- `HTTP.Body.XML.Input` (typealias)
- `HTTP.Body.XML.Output` (typealias)
- `HTTP.Reply.XML` (struct)
- `HTTP.Reply.XML.Body` (typealias)
- `HTTP.Reply.XML.Buffer` (typealias)
- `HTTP.Reply.XML.Failure` (typealias)
- `HTTP.Reply.XML.Input` (typealias)
- `HTTP.Reply.XML.Output` (typealias)
