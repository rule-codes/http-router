#if Either
    import Byte
    import Coder
    import Either
    import HTTP
    import HTTP_Router_Reply
    import HTTP_Router
    import Parser
    import IETF_RFC_9110
    import Serializer

    func bytes(_ text: String) -> [Byte] {
        text.utf8.map(Byte.init(bitPattern:))
    }

    /// A word of a fixture route: any text, read and printed as itself.
    struct Word: LosslessStringConvertible, Hashable, Sendable {
        let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    /// A limit of a fixture route: an integer, read and printed in decimal.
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
#endif
