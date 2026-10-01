//
//  EncodedKeys.swift
//  StrataTests
//

import Foundation
import Testing

/// Decodes the encoded form back into a plain dictionary, so tests can assert
/// on which keys are present — §4's placed/unplaced distinction is carried by
/// key presence alone, with no discriminator to check.
func encodedKeys(_ value: some Encodable) throws -> Set<String> {
    let data = try JSONEncoder().encode(value)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    return Set(try #require(object).keys)
}
