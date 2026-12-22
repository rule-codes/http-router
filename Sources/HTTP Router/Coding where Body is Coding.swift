public import Coder
public import HTTP
public import Parser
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
        return try HTTP.Router.lending(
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
        try HTTP.Router.lending(
            Self.self,
            { router.body },
            to: { (body: borrowing Body) throws(Body.Failure) in
                try body.serialize(output, into: &buffer)
            }
        )
    }
}
