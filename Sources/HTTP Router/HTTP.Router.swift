public import Byte
public import Coder
public import HTTP
public import IETF_RFC_9110
import Parser
import Serializer

extension HTTP {

    public enum Router {}
}

extension HTTP.Router {

    public typealias `Protocol`<Route> = Coding
        & Parsing<HTTP.Router.Request, Route, HTTP.Router.Error>
        & Serializing<Route, HTTP.Router.Request, HTTP.Router.Error>
    where Route: ~Copyable

    public typealias Request = HTTP.Message.Request<[Byte]>

    public typealias Response = HTTP.Message.Response<[Byte]>
}
