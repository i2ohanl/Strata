//
//  EncodedKeys.swift
//  StrataTests
//

import Foundation
import Testing

func encodedKeys(_ value: some Encodable) throws -> Set<String> {
    let data = try JSONEncoder().encode(value)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    return Set(try #require(object).keys)
}
