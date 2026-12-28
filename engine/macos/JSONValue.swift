import Foundation

/// 配方保留原有 Codable 格式；Go 與傳輸層不重新定義底片運算參數。
enum JSONValue: Codable, Equatable {
    case object([String: JSONValue]), array([JSONValue]), string(String), number(Double), bool(Bool), null

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer()
        if value.decodeNil() { self = .null }
        else if let v = try? value.decode(Bool.self) { self = .bool(v) }
        else if let v = try? value.decode(Double.self) { self = .number(v) }
        else if let v = try? value.decode(String.self) { self = .string(v) }
        else if let v = try? value.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try value.decode([String: JSONValue].self)) }
    }
    func encode(to encoder: Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .object(let v): try value.encode(v)
        case .array(let v): try value.encode(v)
        case .string(let v): try value.encode(v)
        case .number(let v): try value.encode(v)
        case .bool(let v): try value.encode(v)
        case .null: try value.encodeNil()
        }
    }
    /// 直接轉換常見的 Foundation 容器；圖片等長字串不必先編碼成 JSON 再解析。其他型別傳回 nil。
    init?(foundation value: Any) {
        switch value {
        case let v as JSONValue: self = v
        case let v as String: self = .string(v)
        case let v as NSNumber:
            guard CFGetTypeID(v) == CFBooleanGetTypeID() || v.doubleValue.isFinite else { return nil }
            self = CFGetTypeID(v) == CFBooleanGetTypeID() ? .bool(v.boolValue) : .number(v.doubleValue)
        case is NSNull: self = .null
        case let v as [String: Any]:
            var result: [String: JSONValue] = [:]
            for (key, item) in v { guard let item = JSONValue(foundation: item) else { return nil }; result[key] = item }
            self = .object(result)
        case let v as [Any]:
            var result: [JSONValue] = []
            for item in v { guard let item = JSONValue(foundation: item) else { return nil }; result.append(item) }
            self = .array(result)
        default: return nil
        }
    }
    static func from<T: Encodable>(_ value: T) throws -> Self {
        try JSONDecoder().decode(Self.self, from: JSONEncoder().encode(value))
    }
    func decoded<T: Decodable>(_ type: T.Type) throws -> T {
        try JSONDecoder().decode(type, from: JSONEncoder().encode(self))
    }
}
