import COpenSSL

enum ProbeError: Error { case hmacFailed(String), mismatch(String) }

func hmac(_ digest: String, key: [UInt8], message: [UInt8]) throws -> String {
    var output = [UInt8](repeating: 0, count: 64)
    var length = 0
    let succeeded = key.withUnsafeBytes { keyBytes in
        message.withUnsafeBufferPointer { messageBytes in
            output.withUnsafeMutableBufferPointer { result in
                EVP_Q_mac(nil, "HMAC", nil, digest, nil,
                          keyBytes.baseAddress, key.count,
                          messageBytes.baseAddress, message.count,
                          result.baseAddress, result.count, &length) != nil
            }
        }
    }
    guard succeeded, (1...output.count).contains(length) else { throw ProbeError.hmacFailed(digest) }
    return output.prefix(length).map { byte in
        let hex = String(byte, radix: 16)
        return hex.count == 1 ? "0" + hex : hex
    }.joined()
}

let vectors: [(String, Int, String)] = [
    ("SHA1", 20, "b617318655057264e28bc0b6fb378c8ef146be00"),
    ("SHA256", 20, "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7"),
    ("SHA512", 20, "87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854"),
    ("MD5", 16, "9294727a3638bb1c13f48ef8158bfc9d"),
]
print(String(cString: OpenSSL_version(0)))
for (digest, keyLength, expected) in vectors {
    let actual = try hmac(digest, key: [UInt8](repeating: 0x0b, count: keyLength), message: Array("Hi There".utf8))
    guard actual == expected else { throw ProbeError.mismatch(digest) }
    print("\(digest) HMAC: PASS")
}
do {
    _ = try hmac("NOT-A-DIGEST", key: [1], message: [2])
    throw ProbeError.mismatch("invalid digest must fail")
} catch ProbeError.hmacFailed {
    print("Invalid digest error handling: PASS")
}
