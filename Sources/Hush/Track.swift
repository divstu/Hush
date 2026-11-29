import Foundation

/// One bundled track. The manifest (tracks.json) lives in the app bundle's
/// Resources folder next to the Tracks/ directory.
struct Track: Codable, Identifiable, Equatable {
    var id: String { file }
    let file: String        // e.g. "Tracks/01-moonlit-piano.m4a"
    let title: String
    let vibe: String        // e.g. "Calm piano"
}
