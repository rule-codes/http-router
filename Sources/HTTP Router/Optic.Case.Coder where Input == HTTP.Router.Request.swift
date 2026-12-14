public import Coder
public import HTTP
public import Map

extension Optic.Case.Coder where Input == HTTP.Router.Request, Source: Copyable, Content.Failure == HTTP.Router.Error {

    @inlinable
    public init(
        _ prism: Optic::Optic<Source, Source, Focus, Focus>.Prism,
        @Coder::Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> content: () -> Content
    ) where Content.Buffer == HTTP.Router.Request {
        self.init(prism, absent: .mismatch, content: content)
    }

    @inlinable
    public init(
        _ case: Optic::Optic<Source, Source, Focus, Focus>.Case,
        @Coder::Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> content: () -> Content
    ) where Content.Buffer == HTTP.Router.Request {
        self.init(`case`, absent: .mismatch, content: content)
    }
}

extension Optic.Case.Coder where Input == HTTP.Router.Request, Source: Copyable {

    @inlinable
    public init<Parts: Coding, A, B>(
        _ case: Optic::Optic<Source, Source, Focus, Focus>.Case,
        @Coder::Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> content: () -> Parts
    )
    where
        Parts.Input == HTTP.Router.Request,
        Parts.Buffer == HTTP.Router.Request,
        Parts.Failure == HTTP.Router.Error,
        Parts.Output == Pair<A, B>,
        Focus == (A, B),
        Content == Map<Pair<A, B>, (A, B), HTTP.Router.Error>.Coder<Parts>
    {
        self.init(`case`, absent: .mismatch, content: content)
    }

    @inlinable
    public init<Parts: Coding, A, B, C>(
        _ case: Optic::Optic<Source, Source, Focus, Focus>.Case,
        @Coder::Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> content: () -> Parts
    )
    where
        Parts.Input == HTTP.Router.Request,
        Parts.Buffer == HTTP.Router.Request,
        Parts.Failure == HTTP.Router.Error,
        Parts.Output == Pair<Pair<A, B>, C>,
        Focus == (A, B, C),
        Content == Map<Pair<Pair<A, B>, C>, (A, B, C), HTTP.Router.Error>.Coder<Parts>
    {
        self.init(`case`, absent: .mismatch, content: content)
    }

    @inlinable
    public init<Parts: Coding, A, B, C, D>(
        _ case: Optic::Optic<Source, Source, Focus, Focus>.Case,
        @Coder::Coder.Builder<HTTP.Router.Request, HTTP.Router.Request> content: () -> Parts
    )
    where
        Parts.Input == HTTP.Router.Request,
        Parts.Buffer == HTTP.Router.Request,
        Parts.Failure == HTTP.Router.Error,
        Parts.Output == Pair<Pair<Pair<A, B>, C>, D>,
        Focus == (A, B, C, D),
        Content == Map<Pair<Pair<Pair<A, B>, C>, D>, (A, B, C, D), HTTP.Router.Error>.Coder<Parts>
    {
        self.init(`case`, absent: .mismatch, content: content)
    }
}
