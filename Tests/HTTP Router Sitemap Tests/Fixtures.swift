#if Sitemap
    import Coder
    import HTTP
    import HTTP_Router
    import Parser
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Serializer

    enum Page: Hashable, Sendable {
        case home(language: String?)
        case item(language: String?, name: String)
        case search(String)
        case elsewhere
        case unknown
    }

    extension Page {

        struct Router: Parsing, Serializing, Coding, Sendable {
            typealias Input = HTTP.Router.Request
            typealias Output = Page
            typealias Buffer = HTTP.Router.Request
            typealias Failure = HTTP.Router.Error
            typealias Body = Never

            static func target(_ text: String) throws(Failure) -> HTTP.Target {
                do throws(HTTP.Target.Error) {
                    return try HTTP.Target(text)
                } catch {
                    throw .unprintable
                }
            }

            borrowing func parse(_ input: inout Input) throws(Failure) -> Page {
                throw .mismatch
            }

            func serialize(_ output: Page, into buffer: inout Buffer) throws(Failure) {
                switch output {
                case .home(let language):
                    buffer.target = try Self.target(language.map { "/\($0)" } ?? "/")

                case .item(let language, let name):
                    buffer.target = try Self.target((language.map { "/\($0)" } ?? "") + "/items/\(name)")

                case .search(let text):
                    buffer.target = try Self.target("/search?q=\(text)&page=1")

                case .elsewhere:
                    buffer.target = try Self.target("https://elsewhere.example/")

                case .unknown:
                    throw .mismatch
                }
            }
        }
    }
#endif
