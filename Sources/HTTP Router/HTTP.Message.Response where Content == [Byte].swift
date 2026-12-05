public import Byte
public import Checkpoint
public import HTTP
public import IETF_RFC_9110

extension HTTP.Message.Response: @retroactive Checkpoint.`Protocol` where Content == [Byte] {

    public typealias Checkpoint = Self

    @inlinable
    public var checkpoint: Self {
        self
    }

    @inlinable
    public mutating func seek(to checkpoint: Self) {
        self = checkpoint
    }
}
