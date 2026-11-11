//
//  MainMode.swift
//  Strata
//

enum MainMode: String, CaseIterable, Identifiable {
    case project = "Project"
    case calendar = "Calendar"

    var id: Self { self }
}
