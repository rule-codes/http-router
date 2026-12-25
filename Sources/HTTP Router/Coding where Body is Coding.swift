public import Coder
public import HTTP
public import Parser
import Pool_Unbounded
public import Serializer

extension Coding
where
    Body: Coding,
    Body.Input == HTTP.Router.Request,
    Body.Output: Escapable,
    Body.Buffer == HTTP.Router.Request,
    Body.Failure == HTTP.Router.Error
{

    public borrowing func parse(_ input: inout Body.Input) throws(Body.Failure) -> Body.Output {
        guard MemoryLayout<Self>.size == 0 else { return try body.parse(&input) }
        let router = copy self
        // SAFETY: a route, and what it reads or prints, keeps no reference to the router that read or printed it.
        return try unsafe Pool.Unbounded.unchecked(
            Self.self,
            { router.body },
            to: { (body: borrowing Body) throws(Body.Failure) -> Body.Output in
                try body.parse(&input)
            }
        )
    }

    public borrowing func serialize(_ output: borrowing Body.Output, into buffer: inout Body.Buffer) throws(Body.Failure) {
        guard MemoryLayout<Self>.size == 0 else { return try body.serialize(output, into: &buffer) }
        let router = copy self
        // SAFETY: a route, and what it reads or prints, keeps no reference to the router that read or printed it.
        try unsafe Pool.Unbounded.unchecked(
            Self.self,
            { router.body },
            to: { (body: borrowing Body) throws(Body.Failure) in
                try body.serialize(output, into: &buffer)
            }
        )
    }
}
