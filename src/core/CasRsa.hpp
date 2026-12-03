// src/core/CasRsa.hpp
// CAS 口令加密：RSA / PKCS#1 v1.5，与登录页 JSEncrypt 同口径。
// RSA / PKCS#1 v1.5 password encryption, matching the login page's JSEncrypt.
//
// 为什么自己实现 / Why hand-rolled:
// 部署侧的 HTTPS 走 Windows Schannel（dist/tls/qschannelbackend.dll），
// 运行时不带 libcrypto；Qt 也没有公钥加密 API，所以只能自己算模幂。
// The deployed build uses Schannel and ships no libcrypto; Qt exposes no
// public-key encryption API either, so modular exponentiation lives here.
//
// 本文件只用标准库，不依赖 Qt / OpenSSL，便于脱离应用单独验证。
// Standard library only — no Qt, no OpenSSL — so it can be verified standalone.
#ifndef GDEI_CAS_RSA_HPP
#define GDEI_CAS_RSA_HPP

#include <string>
#include <vector>

namespace gdei::cas {

using Bytes = std::vector<unsigned char>;

// ---- Base64 / Base64 ----
Bytes fromBase64(const std::string& text);
std::string toBase64(const Bytes& data);

// ---- 公钥解析 / Public key parsing ----
// 解析 DER 编码的 SubjectPublicKeyInfo（rsaEncryption），取出模数 n 与指数 e。
// 两者都是大端无符号字节串，已去掉前导 0。
// Parse a DER SubjectPublicKeyInfo (rsaEncryption) into big-endian modulus and
// exponent, with leading zero bytes stripped.
bool parsePublicKey(const Bytes& spkiDer, Bytes& modulus, Bytes& exponent);

// ---- 加密 / Encryption ----
// RSA / PKCS#1 v1.5 加密，返回 k（模数字节长）的大端密文。
// randBytes 非空时从中取填充字节，仅用于可复现测试；不足则失败。
// Encrypt with PKCS#1 v1.5 padding and return the k-byte big-endian ciphertext.
// `randBytes`, when supplied, is consumed for the padding bytes so tests can be
// deterministic; running out of it is an error.
Bytes encryptPkcs1v15(const Bytes& spkiDer, const Bytes& message,
                      const Bytes* randBytes = nullptr);

// 便捷入口：Base64 公钥 + 明文 → Base64 密文。失败返回空串。
// Convenience: base64 SPKI + plaintext -> base64 ciphertext (empty on failure).
std::string encryptPkcs1v15Base64(const std::string& base64Spki,
                                  const std::string& plaintext);

} // namespace gdei::cas

#endif // GDEI_CAS_RSA_HPP
