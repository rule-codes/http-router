import HTTP
package import IETF_RFC_9110

extension HTTP.MediaType {

    package func shares(essenceWith other: Self) -> Swift.Bool {
        "\(type)/\(subtype)".lowercased() == "\(other.type)/\(other.subtype)".lowercased()
    }
}
