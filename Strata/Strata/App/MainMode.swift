//
//  MainMode.swift
//  Strata
//

enum MainMode: String, CaseIterable, Identifiable {
    case calendar = "Calendar"
    case project = "Project"

    var id: Self { self }
}
