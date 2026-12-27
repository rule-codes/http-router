#if Sitemap
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Sitemap

    extension Sitemap::Sitemap.Location {

        public init<Router: Coding>(
            _ route: borrowing Router.Output,
            router: Router,
            base: IETF.RFC.`3986`.URI
        ) throws(HTTP.Sitemap.Error)
        where
            Router.Buffer == HTTP.Router.Request,
            Router.Output: ~Copyable & Escapable,
            Router.Failure == HTTP.Router.Error
        {
            let request: HTTP.Router.Request
            do throws(HTTP.Router.Error) {
                request = try HTTP.request(router, for: route)
            } catch {
                throw .route(error)
            }
            guard case .origin(let path, let query) = request.target else {
                throw .route(.unprintable)
            }
            var located = base
            if !path.isEmpty || query != nil {
                let joined: IETF.RFC.`3986`.URI.Path
                do throws(IETF.RFC.`3986`.URI.Path.Error) {
                    var segments = base.path.segments
                    if segments.last?.isEmpty == true { segments = segments.dropLast() }
                    joined = try IETF.RFC.`3986`.URI.Path(segments: segments + path.segments, root: .rooted)
                } catch {
                    throw .route(.unprintable)
                }
                do throws(IETF.RFC.`3986`.Error) {
                    located = try base.settingPath(joined).settingQuery(query)
                } catch {
                    throw .route(.unprintable)
                }
            }
            do throws(Sitemap::Sitemap.Location.Error) {
                try self.init(located)
            } catch {
                throw .location(error)
            }
        }
    }
#endif
