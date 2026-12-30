#if Interface
    public import Async_Sequence
    public import HTTP

    extension HTTP {
        public typealias Stream<Element: Sendable, Failure: Swift.Error> = Async.Sequence.Witness<Element, Failure>
    }
#endif
