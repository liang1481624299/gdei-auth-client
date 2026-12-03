// src/core/CasRsa.cpp
// RSA / PKCS#1 v1.5 加密实现，只用标准库。
// Hand-rolled RSA / PKCS#1 v1.5, standard library only.
#include "core/CasRsa.hpp"

#include <algorithm>
#include <cstdint>
#include <random>

namespace gdei::cas {
namespace {

// ==================== Base64 ====================

const char kBase64Alphabet[] =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

int base64Value(unsigned char c)
{
    if (c >= 'A' && c <= 'Z') return c - 'A';
    if (c >= 'a' && c <= 'z') return c - 'a' + 26;
    if (c >= '0' && c <= '9') return c - '0' + 52;
    if (c == '+') return 62;
    if (c == '/') return 63;
    return -1;
}

// ==================== DER TLV ====================

bool readTlv(const Bytes& der, size_t& pos, unsigned char& tag,
             size_t& length, size_t& contentOffset)
{
    if (pos >= der.size())
        return false;
    tag = der[pos++];
    if (pos >= der.size())
        return false;

    unsigned char first = der[pos++];
    if (first < 0x80) {
        length = first;
    } else {
        const size_t count = first & 0x7Fu;
        // DER 长度最多 4 字节，超出视为异常 / DER lengths beyond 4 bytes are rejected.
        if (count == 0 || count > 4 || pos + count > der.size())
            return false;
        size_t value = 0;
        for (size_t i = 0; i < count; ++i)
            value = (value << 8) | der[pos++];
        length = value;
    }
    if (pos + length > der.size())
        return false;
    contentOffset = pos;
    pos += length;
    return true;
}

void stripLeadingZeros(Bytes& value)
{
    size_t i = 0;
    while (i + 1 < value.size() && value[i] == 0x00)
        ++i;
    if (i > 0)
        value.erase(value.begin(), value.begin() + static_cast<std::ptrdiff_t>(i));
}

// ==================== 大数（limb 小端）/ Big integers, little-endian limbs ====================

using Limbs = std::vector<uint32_t>;

Limbs fromBeBytes(const Bytes& be, size_t width)
{
    Limbs v(width, 0);
    for (size_t i = 0; i < be.size(); ++i) {
        // 字节对齐放置，永远不会跨 limb / Byte-aligned, never straddles limbs.
        const size_t bitIndex = (be.size() - 1 - i) * 8;
        const size_t limb = bitIndex / 32;
        const size_t shift = bitIndex % 32;
        if (limb < width)
            v[limb] |= static_cast<uint32_t>(be[i]) << shift;
    }
    return v;
}

Bytes toBeBytes(const Limbs& v, size_t byteCount)
{
    Bytes out(byteCount, 0x00);
    for (size_t i = 0; i < byteCount; ++i) {
        const size_t bitIndex = (byteCount - 1 - i) * 8;
        const size_t limb = bitIndex / 32;
        const size_t shift = bitIndex % 32;
        const uint32_t word = limb < v.size() ? v[limb] : 0u;
        out[i] = static_cast<unsigned char>((word >> shift) & 0xFFu);
    }
    return out;
}

int compare(const Limbs& a, const Limbs& b)
{
    for (size_t i = a.size(); i-- > 0;) {
        const uint32_t x = i < a.size() ? a[i] : 0u;
        const uint32_t y = i < b.size() ? b[i] : 0u;
        if (x != y)
            return x < y ? -1 : 1;
    }
    return 0;
}

void subInPlace(Limbs& a, const Limbs& b)
{
    int64_t borrow = 0;
    for (size_t i = 0; i < a.size(); ++i) {
        int64_t diff = static_cast<int64_t>(a[i]) - static_cast<int64_t>(b[i]) - borrow;
        borrow = diff < 0 ? 1 : 0;
        if (diff < 0)
            diff += (int64_t{1} << 32);
        a[i] = static_cast<uint32_t>(diff);
    }
}

void addInPlace(Limbs& a, const Limbs& b)
{
    uint64_t carry = 0;
    for (size_t i = 0; i < a.size(); ++i) {
        const uint64_t sum = static_cast<uint64_t>(a[i]) + b[i] + carry;
        a[i] = static_cast<uint32_t>(sum & 0xFFFFFFFFu);
        carry = sum >> 32;
    }
}

void doubleInPlace(Limbs& v)
{
    uint32_t carry = 0;
    for (auto& limb : v) {
        const uint32_t nextCarry = limb >> 31;
        limb = (limb << 1) | carry;
        carry = nextCarry;
    }
}

bool bitAt(const Limbs& v, int index)
{
    const size_t limb = static_cast<size_t>(index) / 32;
    if (limb >= v.size())
        return false;
    return ((v[limb] >> (static_cast<size_t>(index) % 32)) & 1u) != 0;
}

int bitLength(const Limbs& v)
{
    for (size_t i = v.size(); i-- > 0;) {
        if (v[i] == 0)
            continue;
        int bits = 0;
        uint32_t word = v[i];
        while (word != 0) {
            ++bits;
            word >>= 1;
        }
        return static_cast<int>(i * 32) + bits;
    }
    return 0;
}

// (a * b) mod m，逐位「倍加」实现：每一步中间值都 < 2m，一次条件减法即可归约。
// 指数只有 17 位（65537），乘数不多，不需要 Montgomery。
// Schoolbook double-and-add; every intermediate stays below 2m so a single
// conditional subtraction reduces it. The public exponent is 65537, so this
// stays cheap and needs no Montgomery ladder.
Limbs mulMod(const Limbs& a, const Limbs& b, const Limbs& m, size_t width)
{
    Limbs result(width, 0);
    const int bits = bitLength(b);
    for (int i = bits - 1; i >= 0; --i) {
        doubleInPlace(result);
        if (compare(result, m) >= 0)
            subInPlace(result, m);
        if (bitAt(b, i)) {
            addInPlace(result, a);
            if (compare(result, m) >= 0)
                subInPlace(result, m);
        }
    }
    return result;
}

Limbs modPow(const Limbs& base, const Limbs& exponent, const Limbs& modulus, size_t width)
{
    Limbs result(width, 0);
    result[0] = 1u;
    const int bits = bitLength(exponent);
    for (int i = bits - 1; i >= 0; --i) {
        result = mulMod(result, result, modulus, width);
        if (bitAt(exponent, i))
            result = mulMod(result, base, modulus, width);
    }
    return result;
}

unsigned char randomNonZero()
{
    static std::mt19937 rng{std::random_device{}()};
    std::uniform_int_distribution<int> dist(1, 255);
    return static_cast<unsigned char>(dist(rng));
}

} // namespace

// ==================== 对外接口 / Public API ====================

Bytes fromBase64(const std::string& text)
{
    Bytes out;
    out.reserve(text.size() * 3 / 4 + 3);

    uint32_t buffer = 0;
    int bits = 0;
    for (unsigned char c : text) {
        if (c == '=' )
            break;
        const int value = base64Value(c);
        if (value < 0)
            continue; // 跳过换行与空白 / Skip whitespace and newlines.
        buffer = (buffer << 6) | static_cast<uint32_t>(value);
        bits += 6;
        if (bits >= 8) {
            bits -= 8;
            out.push_back(static_cast<unsigned char>((buffer >> bits) & 0xFFu));
        }
    }
    return out;
}

std::string toBase64(const Bytes& data)
{
    std::string out;
    out.reserve((data.size() + 2) / 3 * 4);

    size_t i = 0;
    for (; i + 2 < data.size(); i += 3) {
        const uint32_t triple = (static_cast<uint32_t>(data[i]) << 16)
                              | (static_cast<uint32_t>(data[i + 1]) << 8)
                              | static_cast<uint32_t>(data[i + 2]);
        out.push_back(kBase64Alphabet[(triple >> 18) & 0x3F]);
        out.push_back(kBase64Alphabet[(triple >> 12) & 0x3F]);
        out.push_back(kBase64Alphabet[(triple >> 6) & 0x3F]);
        out.push_back(kBase64Alphabet[triple & 0x3F]);
    }
    const size_t remaining = data.size() - i;
    if (remaining == 1) {
        const uint32_t triple = static_cast<uint32_t>(data[i]) << 16;
        out.push_back(kBase64Alphabet[(triple >> 18) & 0x3F]);
        out.push_back(kBase64Alphabet[(triple >> 12) & 0x3F]);
        out.push_back('=');
        out.push_back('=');
    } else if (remaining == 2) {
        const uint32_t triple = (static_cast<uint32_t>(data[i]) << 16)
                              | (static_cast<uint32_t>(data[i + 1]) << 8);
        out.push_back(kBase64Alphabet[(triple >> 18) & 0x3F]);
        out.push_back(kBase64Alphabet[(triple >> 12) & 0x3F]);
        out.push_back(kBase64Alphabet[(triple >> 6) & 0x3F]);
        out.push_back('=');
    }
    return out;
}

bool parsePublicKey(const Bytes& spkiDer, Bytes& modulus, Bytes& exponent)
{
    size_t pos = 0;
    unsigned char tag = 0;
    size_t length = 0;
    size_t content = 0;

    // SubjectPublicKeyInfo ::= SEQUENCE { algorithm SEQUENCE, subjectPublicKey BIT STRING }
    if (!readTlv(spkiDer, pos, tag, length, content) || tag != 0x30)
        return false;
    size_t cursor = content;

    // AlgorithmIdentifier（rsaEncryption + NULL），内容不参与计算。
    if (!readTlv(spkiDer, cursor, tag, length, content) || tag != 0x30)
        return false;

    // BIT STRING：首字节是未使用位数，必须为 0。
    if (!readTlv(spkiDer, cursor, tag, length, content) || tag != 0x03 || length < 1)
        return false;
    if (spkiDer[content] != 0x00)
        return false;

    size_t inner = content + 1;
    // RSAPublicKey ::= SEQUENCE { modulus INTEGER, publicExponent INTEGER }
    if (!readTlv(spkiDer, inner, tag, length, content) || tag != 0x30)
        return false;

    size_t field = content;
    if (!readTlv(spkiDer, field, tag, length, content) || tag != 0x02)
        return false;
    modulus.assign(spkiDer.begin() + static_cast<std::ptrdiff_t>(content),
                   spkiDer.begin() + static_cast<std::ptrdiff_t>(content + length));

    if (!readTlv(spkiDer, field, tag, length, content) || tag != 0x02)
        return false;
    exponent.assign(spkiDer.begin() + static_cast<std::ptrdiff_t>(content),
                    spkiDer.begin() + static_cast<std::ptrdiff_t>(content + length));

    stripLeadingZeros(modulus);
    stripLeadingZeros(exponent);
    return !modulus.empty() && !exponent.empty();
}

Bytes encryptPkcs1v15(const Bytes& spkiDer, const Bytes& message, const Bytes* randBytes)
{
    Bytes modulus;
    Bytes exponent;
    if (!parsePublicKey(spkiDer, modulus, exponent))
        return {};

    const size_t k = modulus.size();
    // EM = 0x00 || 0x02 || PS || 0x00 || M，至少 11 字节开销。
    if (k < 11 || message.size() + 11 > k)
        return {};

    const size_t psLength = k - message.size() - 3;
    Bytes em(k, 0x00);
    em[0] = 0x00;
    em[1] = 0x02;

    size_t consumed = 0;
    for (size_t i = 0; i < psLength; ++i) {
        unsigned char byte = 0x00;
        if (randBytes) {
            if (consumed >= randBytes->size())
                return {};
            byte = (*randBytes)[consumed++];
            if (byte == 0x00)
                return {}; // 调用方提供的填充必须非零 / Caller-supplied padding must be non-zero.
        } else {
            byte = randomNonZero();
        }
        em[2 + i] = byte;
    }
    em[2 + psLength] = 0x00;
    std::copy(message.begin(), message.end(),
              em.begin() + static_cast<std::ptrdiff_t>(3 + psLength));

    // 移位后最高位仍是 0x00，保证 EM < n；宽度留一个 limb 给倍增进位。
    const size_t width = (k + 3) / 4 + 1;
    const Limbs base = fromBeBytes(em, width);
    const Limbs mod = fromBeBytes(modulus, width);
    const Limbs exp = fromBeBytes(exponent, width);

    if (compare(base, mod) >= 0)
        return {};

    return toBeBytes(modPow(base, exp, mod, width), k);
}

std::string encryptPkcs1v15Base64(const std::string& base64Spki, const std::string& plaintext)
{
    const Bytes der = fromBase64(base64Spki);
    if (der.empty())
        return {};
    const Bytes message(plaintext.begin(), plaintext.end());
    const Bytes cipher = encryptPkcs1v15(der, message, nullptr);
    if (cipher.empty())
        return {};
    return toBase64(cipher);
}

} // namespace gdei::cas
