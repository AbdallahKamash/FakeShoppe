//
//  ProfileChanges.swift
//  FakeShoppe
//

import Foundation

/// The fields to change on a profile. Only the non-nil fields are sent: the
/// synthesized `Encodable` leaves nil optionals out of the JSON, so changing the
/// name can never clear the photo.
nonisolated struct ProfileChanges: Encodable, Equatable, Sendable {
    var name: String?
    var image: String?
    var firstTime: Bool?
    var verified: Bool?

    var isEmpty: Bool { name == nil && image == nil && firstTime == nil && verified == nil }
}

extension Profile {
    /// This profile with `changes` applied, for updating the local copy after a save.
    nonisolated func applying(_ changes: ProfileChanges) -> Profile {
        Profile(id: id,
                name: changes.name ?? name,
                email: email,
                image: changes.image ?? image,
                firstTime: changes.firstTime ?? firstTime,
                verified: changes.verified ?? verified)
    }
}
