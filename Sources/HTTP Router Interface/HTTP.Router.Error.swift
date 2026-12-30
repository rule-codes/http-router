#if Interface
    import Either
    import HTTP
    import HTTP_Router
    import IETF_RFC_9110

    extension HTTP.Router.Error {

        func absent() throws(HTTP.Router.Error) -> Self {
            guard isAbsent else { throw self }
            return self
        }

        func unanswered() throws(HTTP.Router.Error) -> HTTP.Router.Answer? {
            guard self == .mismatch else { throw self }
            return nil
        }
    }
#endif
