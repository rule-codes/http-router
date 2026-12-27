#if Interface
    import HTTP
    import HTTP_Router
    import IETF_RFC_9110

    extension HTTP.Router {

        static func call<Call>(
            strictly request: inout HTTP.Router.Request,
            _ first: (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Call,
            otherwise second: (inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Call
        ) throws(HTTP.Router.Error) -> Call {
            let absent: HTTP.Router.Error
            do throws(HTTP.Router.Error) {
                return try first(&request)
            } catch {
                guard error.isAbsent else { throw error }
                absent = error
            }
            do throws(HTTP.Router.Error) {
                return try second(&request)
            } catch {
                throw error.after(absent)
            }
        }

        @inline(always)
        static func response(
            _ first: () async throws(HTTP.Router.Error) -> HTTP.Router.Response?,
            otherwise second: () async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            let absent: HTTP.Router.Error
            do throws(HTTP.Router.Error) {
                if let response = try await first() { return response }
                absent = .mismatch
            } catch {
                guard error.isAbsent else { throw error }
                absent = error
            }
            return try await response(after: absent, second)
        }

        @inline(always)
        static func response(
            after absent: HTTP.Router.Error,
            _ next: () async throws(HTTP.Router.Error) -> HTTP.Router.Response?
        ) async throws(HTTP.Router.Error) -> HTTP.Router.Response? {
            do throws(HTTP.Router.Error) {
                if let response = try await next() { return response }
            } catch {
                throw error.after(absent)
            }
            guard absent == .mismatch else { throw absent }
            return nil
        }
    }
#endif
