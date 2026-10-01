//
//  BlockRecordError.swift
//  Strata
//

import Foundation

nonisolated enum BlockRecordError: Error, Equatable {
    case unknownType(String)
    case malformedUUID(String)
    case missingBlob(String, type: BlockType)
}
