public import Byte
public import Checkpoint
public import HTTP
public import IETF_RFC_9110

extension HTTP.Message.Request: @retroactive Checkpoint.`Protocol` where Content == [Byte] {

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

extension HTTP.Message.Request where Content == [Byte] {

    public mutating func body<C: HTTP.Body.Coder.`Protocol`>(
        set value: C.Output,
        using coder: C
    ) throws(C.Failure) {
        var bytes: [Byte] = []
        let mediaType = try coder.encode(value, into: &bytes)
        headers.remove(.contentType)
        headers.append(IETF.RFC.`9110`.Field(name: .contentType, value: .init(unchecked: mediaType.value)))
        content = bytes
    }
}
