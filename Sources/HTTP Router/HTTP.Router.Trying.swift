public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP.Router {

    public protocol Trying: Coder.Choice.Balanced.`Protocol`
    where Folded.Input == HTTP.Router.Request, Folded.Buffer == HTTP.Router.Request, Folded.Failure == HTTP.Router.Error {

        func parse(
            _ input: inout HTTP.Router.Request,
            refused: inout HTTP.Router.Refusal?
        ) throws(HTTP.Router.Error) -> Folded.Output

        func serialize(
            _ output: borrowing Folded.Output,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error)
    }
}

extension Coder.Choice.Balanced.Leaf: HTTP.Router.Trying
where
    Alternative: Coding,
    Alternative.Input == HTTP.Router.Request,
    Alternative.Output: ~Copyable & Escapable,
    Alternative.Buffer == HTTP.Router.Request,
    Alternative.Failure == HTTP.Router.Error
{

    @inlinable
    public func parse(
        _ input: inout HTTP.Router.Request,
        refused: inout HTTP.Router.Refusal?
    ) throws(HTTP.Router.Error) -> Alternative.Output {
        do throws(HTTP.Router.Error) {
            return try alternative.parse(&input)
        } catch {
            guard case .refused(let refusal) = error else { throw error }
            if refused == nil { refused = refusal }
            throw .mismatch
        }
    }

    @inlinable
    public func serialize(
        _ output: borrowing Alternative.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        try alternative.serialize(output, into: &buffer)
    }
}

extension Coder.Choice.Balanced.Pair: HTTP.Router.Trying
where
    Earlier: HTTP.Router.Trying,
    Later: HTTP.Router.Trying,
    Earlier.Folded.Output == Later.Folded.Output
{

    @inlinable
    public func parse(
        _ input: inout HTTP.Router.Request,
        refused: inout HTTP.Router.Refusal?
    ) throws(HTTP.Router.Error) -> Earlier.Folded.Output {
        let checkpoint = input
        do throws(HTTP.Router.Error) {
            return try earlier.parse(&input, refused: &refused)
        } catch {
            guard error == .mismatch else { throw error }
            input = checkpoint
            do throws(HTTP.Router.Error) {
                return try later.parse(&input, refused: &refused)
            } catch {
                if error == .mismatch { input = checkpoint }
                throw error
            }
        }
    }

    @inlinable
    public func serialize(
        _ output: borrowing Earlier.Folded.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        let checkpoint = buffer
        do throws(HTTP.Router.Error) {
            try earlier.serialize(output, into: &buffer)
        } catch {
            guard error == .mismatch else { throw error }
            buffer = checkpoint
            do throws(HTTP.Router.Error) {
                try later.serialize(output, into: &buffer)
            } catch {
                if error == .mismatch { buffer = checkpoint }
                throw error
            }
        }
    }
}

extension Coder.Choice.Balanced.Full: HTTP.Router.Trying
where
    Tree: HTTP.Router.Trying,
    Higher: HTTP.Router.Trying,
    Higher.Folded.Output == Tree.Folded.Output
{

    @inlinable
    public func parse(
        _ input: inout HTTP.Router.Request,
        refused: inout HTTP.Router.Refusal?
    ) throws(HTTP.Router.Error) -> Tree.Folded.Output {
        let checkpoint = input
        do throws(HTTP.Router.Error) {
            return try higher.parse(&input, refused: &refused)
        } catch {
            guard error == .mismatch else { throw error }
            input = checkpoint
            do throws(HTTP.Router.Error) {
                return try tree.parse(&input, refused: &refused)
            } catch {
                if error == .mismatch { input = checkpoint }
                throw error
            }
        }
    }

    @inlinable
    public func serialize(
        _ output: borrowing Tree.Folded.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        let checkpoint = buffer
        do throws(HTTP.Router.Error) {
            try higher.serialize(output, into: &buffer)
        } catch {
            guard error == .mismatch else { throw error }
            buffer = checkpoint
            do throws(HTTP.Router.Error) {
                try tree.serialize(output, into: &buffer)
            } catch {
                if error == .mismatch { buffer = checkpoint }
                throw error
            }
        }
    }
}

extension Coder.Choice.Balanced.Top: HTTP.Router.Trying where Tree: HTTP.Router.Trying {

    @inlinable
    public func parse(
        _ input: inout HTTP.Router.Request,
        refused: inout HTTP.Router.Refusal?
    ) throws(HTTP.Router.Error) -> Tree.Folded.Output {
        try tree.parse(&input, refused: &refused)
    }

    @inlinable
    public func serialize(
        _ output: borrowing Tree.Folded.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        try tree.serialize(output, into: &buffer)
    }
}

extension Coder.Choice.Balanced.Vacant: HTTP.Router.Trying where Higher: HTTP.Router.Trying {

    @inlinable
    public func parse(
        _ input: inout HTTP.Router.Request,
        refused: inout HTTP.Router.Refusal?
    ) throws(HTTP.Router.Error) -> Higher.Folded.Output {
        try higher.parse(&input, refused: &refused)
    }

    @inlinable
    public func serialize(
        _ output: borrowing Higher.Folded.Output,
        into buffer: inout HTTP.Router.Request
    ) throws(HTTP.Router.Error) {
        try higher.serialize(output, into: &buffer)
    }
}
