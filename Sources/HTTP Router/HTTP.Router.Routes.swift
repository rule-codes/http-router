public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Router {

    public struct Routes<Tree: HTTP.Router.Trying> {

        public let tree: Tree

        @inlinable
        public init(_ tree: Tree) {
            self.tree = tree
        }
    }
}

extension HTTP.Router.Routes: Sendable where Tree: Sendable {}

extension HTTP.Router.Routes: Parsing, Serializing, Coding {

    public typealias Input = HTTP.Router.Request

    public typealias Output = Tree.Folded.Output

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    @inlinable
    public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Tree.Folded.Output {
        var refused: HTTP.Router.Refusal?
        do throws(HTTP.Router.Error) {
            return try tree.parse(&input, refused: &refused)
        } catch {
            guard error == .mismatch, let refused else { throw error }
            throw .refused(refused)
        }
    }

    @inlinable
    public borrowing func serialize(
        _ output: borrowing Tree.Folded.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        try tree.serialize(output, into: &buffer)
    }
}

extension HTTP.Router.Routes: Swift.Equatable where Tree: Swift.Equatable {}
extension HTTP.Router.Routes: Swift.Hashable where Tree: Swift.Hashable {}
