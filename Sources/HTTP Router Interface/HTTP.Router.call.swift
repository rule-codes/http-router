#if Interface
    import HTTP
    import HTTP_Router
    import IETF_RFC_9110

    extension HTTP.Router {

        @inline(always)
        static func call<Call>(
            strictly request: inout HTTP.Router.Request,
            _ first: (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Call,
            otherwise second: (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Call
        ) throws(HTTP.Router.Error) -> Call {
            let absent: HTTP.Router.Error
            do throws(HTTP.Router.Error) {
                return try first(&request)
            } catch {
                absent = try error.absent()
            }
            do throws(HTTP.Router.Error) {
                return try second(&request)
            } catch {
                throw error.after(absent)
            }
        }
    }
#endif
