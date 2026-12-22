//
//  EditProfileModel.swift
//  FakeShoppe
//

import Foundation
import Observation

/// Changing the name, email and password. Each saves on its own and keeps its own errors.
@Observable
final class EditProfileModel {
    enum Field: Hashable { case name, email, currentPassword, newPassword }

    var name = ""
    var nameError = ""
    var email = ""
    var emailError = ""
    var currentPassword = ""
    var currentPasswordError = ""
    var newPassword = ""
    var newPasswordError = ""
    private(set) var saving: Field?

    func start(with profile: Profile) {
        name = profile.name
        email = profile.email
    }

    /// - Returns: whether it was saved.
    func saveName(in profiles: ProfileStore) async -> Bool {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            nameError = String(localized: "Enter your name.")
            return false
        }
        return await run(.name) { try await profiles.update(ProfileChanges(name: name)) } failed: { self.nameError = $0 }
    }

    func saveEmail(session: SessionStore, current: String) async -> Bool {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Validation.isValidEmail(email) else {
            emailError = Validation.invalidEmailMessage
            return false
        }
        guard email.caseInsensitiveCompare(current) != .orderedSame else {
            emailError = String(localized: "That's already your email.")
            return false
        }
        return await run(.email) { try await session.updateEmail(email) } failed: { self.emailError = $0 }
    }

    func savePassword(session: SessionStore) async -> Bool {
        currentPasswordError = currentPassword.isEmpty ? String(localized: "Enter your current password.") : ""
        newPasswordError = Validation.isStrongPassword(newPassword) ? "" : Validation.weakPasswordMessage
        guard currentPasswordError.isEmpty, newPasswordError.isEmpty, saving == nil else { return false }
        saving = .newPassword
        defer { saving = nil }
        do {
            try await session.changePassword(from: currentPassword, to: newPassword)
            currentPassword = ""
            newPassword = ""
            return true
        } catch AuthFailure.wrongCredentials {
            currentPasswordError = String(localized: "That isn't your current password.")
        } catch {
            newPasswordError = AppError(error, log: .auth).message
        }
        return false
    }

    private func run(_ field: Field, _ change: () async throws -> Void, failed: (String) -> Void) async -> Bool {
        guard saving == nil else { return false }
        saving = field
        defer { saving = nil }
        do {
            try await change()
            return true
        } catch {
            failed(AppError(error, log: .profile).message)
            return false
        }
    }
}
