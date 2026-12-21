//
//  ProfileChanges.swift
//  FakeShoppe
//

import Foundation

/// The fields to change on a profile. Only the non-nil fields are sent: the
/// synthesized `Encodable` leaves nil optionals out of the JSON, so changing the
/// name can never clear the photo. `email` and `verified` aren't here: the server
/// keeps them in step with the account, and clients can't write them.
nonisolated struct ProfileChanges: Encodable, Equatable, Sendable {
    var name: String?
    var image: String?
    var firstTime: Bool?

    var isEmpty: Bool { name == nil && image == nil && firstTime == nil }
}

extension Profile {
    /// This profile with `changes` applied, for updating the local copy after a save.
    nonisolated func applying(_ changes: ProfileChanges) -> Profile {
        Profile(id: id,
                name: changes.name ?? name,
                email: email,
                image: changes.image ?? image,
                firstTime: changes.firstTime ?? firstTime,
                verified: verified)
    }
}
