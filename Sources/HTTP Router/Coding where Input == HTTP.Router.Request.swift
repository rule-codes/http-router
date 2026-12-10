public import Coder
public import HTTP
public import IETF_RFC_9110

extension Coding
where
    Input == HTTP.Router.Request,
    Buffer == HTTP.Router.Request,
    Output: ~Copyable & Escapable,
    Failure == HTTP.Router.Error
{

    public func request(for call: borrowing Output) throws(HTTP.Router.Error) -> HTTP.Router.Request {
        try HTTP.request(self, for: call)
    }

    public func call(for request: HTTP.Router.Request) throws(HTTP.Router.Error) -> Output {
        try HTTP.route(self, request)
    }

    public func target(for call: borrowing Output) throws(HTTP.Router.Error) -> HTTP.Target {
        try HTTP.request(self, for: call).target
    }
}
