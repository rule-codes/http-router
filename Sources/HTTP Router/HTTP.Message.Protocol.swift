public import Checkpoint
public import HTTP
public import IETF_RFC_9110

extension HTTP.Message {

    public protocol `Protocol`: Checkpoint.`Protocol` where Checkpoint == Self {

        associatedtype Content

        var content: Content? { get set }

        static var blank: Self { get }
    }
}

extension HTTP.Message.Request: HTTP.Message.`Protocol`, @retroactive Checkpoint.`Protocol` {

    public typealias Checkpoint = Self

    public static var blank: Self {
        .init(method: .get, target: .asterisk)
    }
}

extension HTTP.Message.Response: HTTP.Message.`Protocol`, @retroactive Checkpoint.`Protocol` {

    public typealias Checkpoint = Self

    public static var blank: Self {
        .init(status: .ok)
    }
}
