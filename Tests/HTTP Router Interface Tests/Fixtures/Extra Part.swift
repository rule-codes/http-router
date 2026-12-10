import HTTP
import HTTP_Router
import HTTP_Router_Interface
import IETF_RFC_9110
import Interface

@Interface
struct Notes: Notes.Interface {
    protocol Interface {
        func read(id: Int, page: Int) -> String
    }
}

extension Notes.Read: HTTP.Routed {
    static var route: HTTP.Route<Input> {
        HTTP.Method.get
        HTTP.Segment("notes")
        HTTP.Segment.Value<Int>()
        HTTP.Segment.Value<Int>()
        HTTP.Segment.Value<Int>()
    }
}
