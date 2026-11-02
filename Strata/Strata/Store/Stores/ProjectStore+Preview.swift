//
//  ProjectStore+Preview.swift
//  Strata
//

#if DEBUG
import Foundation
import GRDB

extension ProjectStore {
    /// An in-memory store holding the wireframe's "Thesis" project and its
    /// page, for previews.
    ///
    /// The sample blocks are written straight to the database — `children`
    /// and `parent_id` together in one transaction (§5 invariant 1) — since
    /// the store has no way to add content blocks until editing exists.
    static func previewThesis() -> ProjectStore {
        let database = try! AppDatabase.inMemory()
        let store = try! ProjectStore(database: database)
        var project = try! store.createProject(title: "Thesis", color: .peach, description: "")
        let ownerID = try! database.ownerID()

        let payloads: [BlockPayload] = [
            .header2(Header2Content(text: "Research question")),
            .text(TextContent(text: "How does sleep regularity, rather than total sleep time, relate to next-day working memory in students during exam periods?")),
            .note(NoteContent(title: "Sample size questions")),
            .todo(TodoContent(text: "Draft lit review outline", done: true)),
            .todo(TodoContent(text: "Collect 20 core papers")),
            .todo(TodoContent(text: "Book library room")),
            .header2(Header2Content(text: "Method")),
            .text(TextContent(text: "A two-week diary study with wrist-worn trackers, followed by an n-back task each morning.")),
        ]
        let children = payloads.map {
            Block(ownerID: ownerID, parentID: project.id, payload: $0, updatedAt: .nowForStorage)
        }
        project.children = children.map(\.id)

        try! database.dbQueue.write { db in
            for child in children { try BlockRecord(child).insert(db) }
            try BlockRecord(project).update(db)
        }
        try! store.load()
        return store
    }
}
#endif
