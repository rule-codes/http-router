#if Dependency
    public import Coder
    import Dependency
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension HTTP.Routable where Router.Output == Self {

        public init?<Content>(_ request: HTTP.Message.Request<Content>) {
            @Dependency(Self.self) var router
            do throws(HTTP.Router.Error) {
                self = try router.call(for: HTTP.Router.Request(method: request.method, target: request.target))
            } catch {
                return nil
            }
        }

        public var address: Swift.String {
            @Dependency(Self.self) var router
            do throws(HTTP.Router.Error) {
                return try router.target(for: self).reference ?? "/"
            } catch {
                return "/"
            }
        }
    }
#endif
