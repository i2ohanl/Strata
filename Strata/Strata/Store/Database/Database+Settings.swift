//
//  Database+Settings.swift
//  Strata
//

import Foundation
import GRDB

/// On `Database`, so a setting can change in the same transaction as the blocks it describes.
nonisolated extension Database {
    func setting(_ key: String) throws -> String? {
        try String.fetchOne(self, sql: "SELECT value FROM settings WHERE key = ?", arguments: [key])
    }

    func setSetting(_ key: String, _ value: String) throws {
        try execute(sql: "INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", arguments: [key, value])
    }

    /// A JSON array of ids; absent reads as empty.
    func settingIDs(_ key: String) throws -> [UUID] {
        try setting(key).map { try JSONDecoder().decode([UUID].self, from: Data($0.utf8)) } ?? []
    }

    func setSettingIDs(_ key: String, _ ids: [UUID]) throws {
        try setSetting(key, String(decoding: try JSONEncoder().encode(ids), as: UTF8.self))
    }
}
