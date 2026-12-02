import Foundation
import COpenSSL

/// Computes HMACs for the OTP algorithms supported by the account model.
/// Authentication logic depends on the algorithm, never on a provider.
public protocol HmacProvider {
    func hmac(_ algorithm: OTPAlgorithm, key: [UInt8], message: [UInt8]) -> [UInt8]?
}

/// CryptoKit backed provider, used on Apple platforms while OpenSSL native
/// integration is validated.
public struct CryptoKitHmacProvider: HmacProvider, Sendable {
    public init() {}

    public func hmac(_ algorithm: OTPAlgorithm, key: [UInt8], message: [UInt8]) -> [UInt8]? {
        guard !key.isEmpty, !message.isEmpty else { return nil }
        let symmetricKey = SymmetricKey(data: Data(key))
        let mac: [UInt8]
        switch algorithm {
        case .sha1: mac = Array(HMAC<Insecure.SHA1>.authenticationCode(for: Data(message), using: symmetricKey))
        case .sha256: mac = Array(HMAC<SHA256>.authenticationCode(for: Data(message), using: symmetricKey))
        case .sha512: mac = Array(HMAC<SHA512>.authenticationCode(for: Data(message), using: symmetricKey))
        case .md5: mac = Array(HMAC<Insecure.MD5>.authenticationCode(for: Data(message), using: symmetricKey))
        }
        return mac
    }
}

/// OpenSSL backed provider using the EVP HMAC interface.
public struct OpenSSLHmacProvider: HmacProvider, Sendable {
    public init() {}

    public func hmac(_ algorithm: OTPAlgorithm, key: [UInt8], message: [UInt8]) -> [UInt8]? {
        var output = [UInt8](repeating: 0, count: 64)
        var length = 0
        let digest: UnsafePointer<CChar>? = {
            switch algorithm {
            case .sha1: return "SHA1"
            case .sha256: return "SHA256"
            case .sha512: return "SHA512"
            case .md5: return "MD5"
            }
        }()
        guard let digest else { return nil }
        let succeeded = key.withUnsafeBytes { keyBytes in
            message.withUnsafeBufferPointer { messageBytes in
                output.withUnsafeMutableBufferPointer { result in
                    EVP_Q_mac(nil, "HMAC", nil, digest, nil, keyBytes.baseAddress, key.count, messageBytes.baseAddress, messageBytes.count, result.baseAddress, result.count, &length) != nil
                }
            }
        }
        guard succeeded, (1...output.count).contains(length) else { return nil }
        return Array(output.prefix(Int(length)))
    }
}
