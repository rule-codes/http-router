#if Either
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router_Reply
    import HTTP_Router
    import Parser
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Serializer

    func bytes(_ text: String) -> [Byte] {
        text.utf8.map(Byte.init(bitPattern:))
    }

    struct Word: LosslessStringConvertible, Hashable, Sendable {
        let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    struct Limit: LosslessStringConvertible, Hashable, Sendable {
        let value: Int

        init(_ value: Int) {
            self.value = value
        }

        init?(_ description: String) {
            guard let value = Int(description) else { return nil }
            self.init(value)
        }

        var description: String {
            value.description
        }
    }

    enum Refusal: Swift.Error, Equatable {

        case refused

        struct Coder: Coding {
            var body:
                some Coding
                    & Parsing<ArraySlice<Byte>, Refusal, Swift.String.Coder.Error>
                    & Serializing<Refusal, [Byte], Swift.String.Coder.Error>
            {
                return Swift.String.Coder().map(
                    to: { _ in Refusal.refused },
                    from: { _ in "refused" }
                )
            }
        }
    }

    enum Ineffable: Equatable {

        case value

        struct Coder: Byte.Coding<Ineffable, Swift.String.Coder.Error> {

            func parse(_ input: inout ArraySlice<Byte>) throws(Swift.String.Coder.Error) -> Ineffable {
                input = input[input.endIndex...]
                return .value
            }

            func serialize(_ output: Ineffable, into buffer: inout [Byte]) throws(Swift.String.Coder.Error) {
                throw .invalid
            }
        }

    }

    enum Page: Equatable, Sendable {
        case welcome(Word)
        case retry(Word)
    }

    struct Pages: Coding {

        typealias Input = HTTP.Router.Request

        typealias Output = Page

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Page {
            let start = input
            do throws(HTTP.Router.Error) {
                try HTTP.Segment("welcome").parse(&input)
                return .welcome(try HTTP.Segment.Value<Word>().parse(&input))
            } catch {
                guard error == .mismatch else { throw error }
                input = start
            }
            try HTTP.Segment("retry").parse(&input)
            return .retry(try HTTP.Segment.Value<Word>().parse(&input))
        }

        func serialize(_ output: Page, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            switch output {
            case .welcome(let word):
                try HTTP.Segment("welcome").serialize((), into: &buffer)
                try HTTP.Segment.Value<Word>().serialize(word, into: &buffer)

            case .retry(let word):
                try HTTP.Segment("retry").serialize((), into: &buffer)
                try HTTP.Segment.Value<Word>().serialize(word, into: &buffer)
            }
        }
    }

    enum Spot: Equatable, Sendable {
        case top
        case section(Swift.String)
    }

    struct Spots: Coding {

        typealias Input = IETF.RFC.`3986`.URI.Fragment?

        typealias Output = Spot

        typealias Buffer = IETF.RFC.`3986`.URI.Fragment?

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        func parse(_ input: inout IETF.RFC.`3986`.URI.Fragment?) throws(HTTP.Router.Error) -> Spot {
            guard let fragment = input else { return .top }
            guard fragment.description.hasPrefix("section-") else { throw .mismatch }
            input = nil
            return .section(Swift.String(fragment.description.dropFirst("section-".count)))
        }

        func serialize(_ output: Spot, into buffer: inout IETF.RFC.`3986`.URI.Fragment?) throws(HTTP.Router.Error) {
            guard case .section(let name) = output else { return }
            do {
                buffer = try IETF.RFC.`3986`.URI.Fragment("section-\(name)")
            } catch {
                throw .unprintable
            }
        }
    }

    struct Targets: Coding {

        typealias Input = HTTP.Router.Request

        typealias Output = HTTP.Target

        typealias Buffer = HTTP.Router.Request

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> HTTP.Target {
            input.target
        }

        func serialize(_ output: HTTP.Target, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
            buffer.target = output
        }
    }
#endif
