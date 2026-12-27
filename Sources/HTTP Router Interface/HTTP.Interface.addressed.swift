#if Interface
    public import HTTP
    public import HTTP_Router

    extension HTTP.Interface {

        public static func addressed(_ request: HTTP.Router.Request) -> Swift.Bool {
            do throws(HTTP.Router.Error) {
                _ = try HTTP.route(router, request)
                return true
            } catch {
                return error != .mismatch
            }
        }
    }
#endif
