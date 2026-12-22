//
//  AddressesView.swift
//  FakeShoppe
//

import SwiftUI

struct AddressesView: View {
    @Environment(ShopServices.self) private var services

    var body: some View {
        AddressList(model: AddressesModel(service: services.addresses))
    }
}

private struct AddressList: View {
    @State var model: AddressesModel
    @State private var editing: SavedAddress?
    @Environment(\.toast) private var toast

    var body: some View {
        Group {
            if let message = model.state.errorMessage {
                ErrorStateView(title: String(localized: "Couldn't load your addresses"), message: message) { await model.load() }
            } else if model.state.value == nil {
                ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.addresses.isEmpty {
                EmptyStateView(title: String(localized: "No addresses yet"), systemImage: "house",
                               message: String(localized: "Save one, and checkout fills it in for you."),
                               actionTitle: String(localized: "Add Address"), action: add)
            } else {
                List {
                    ForEach(model.addresses) { address in
                        row(address)
                    }
                    .listRowBackground(Color.surfaceSunken)
                }
                .scrollContentBackground(.hidden)
                .refreshable { await model.load() }
            }
        }
        .background(Color.ground)
        .navigationTitle("Addresses")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button("Add Address", systemImage: "plus", action: add) }
        }
        .task { await model.load() }
        .sheet(item: $editing) { address in
            AddressEditor(address: address, isNew: !model.addresses.contains { $0.id == address.id }) { try await model.save($0) }
        }
    }

    private func add() {
        editing = SavedAddress(address: .empty)
    }

    private func row(_ address: SavedAddress) -> some View {
        Button { editing = address } label: {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack {
                    Text(address.address.name).font(.callout.weight(.semibold))
                    if address.isDefault {
                        Text("Default")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, Spacing.sm)
                            .padding(.vertical, Spacing.xxs)
                            .background(Color.brandSoft, in: Capsule())
                    }
                }
                Text(address.address.oneLine).font(.footnote).foregroundStyle(Color.textSecondary)
            }
            .foregroundStyle(Color.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Edits this address")
        .swipeActions(edge: .trailing) {
            Button("Delete", systemImage: "trash", role: .destructive) { delete(address) }
            if !address.isDefault {
                Button("Make Default", systemImage: "star") { run { try await model.makeDefault(address) } }.tint(Color.brand)
            }
        }
        .contextMenu {
            Button("Edit", systemImage: "pencil") { editing = address }
            if !address.isDefault {
                Button("Make Default", systemImage: "star") { run { try await model.makeDefault(address) } }
            }
            Button("Delete", systemImage: "trash", role: .destructive) { delete(address) }
        }
    }

    private func delete(_ address: SavedAddress) {
        run {
            try await model.delete(address)
            toast(String(localized: "Address deleted."), action: ToastAction(title: String(localized: "Undo")) { run { try await model.save(address) } })
        }
    }

    private func run(_ change: @escaping () async throws -> Void) {
        Task {
            do { try await change() } catch { toast(AppError(error, log: .app).message, type: .error) }
        }
    }
}

private struct AddressEditor: View {
    let address: SavedAddress
    let isNew: Bool
    let onSave: (SavedAddress) async throws -> Void

    @State private var draft: AddressDraft
    @State private var isDefault: Bool
    @State private var isSaving = false
    @State private var errorText: String?
    @FocusState private var focus: AddressField?
    @Environment(\.dismiss) private var dismiss

    init(address: SavedAddress, isNew: Bool, onSave: @escaping (SavedAddress) async throws -> Void) {
        self.address = address
        self.isNew = isNew
        self.onSave = onSave
        _draft = State(initialValue: AddressDraft(address.address))
        _isDefault = State(initialValue: address.isDefault)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    AddressForm(draft: $draft, focus: $focus)
                    // The default changes by choosing another one, so there always is one.
                    Toggle("Use as my default address", isOn: $isDefault).disabled(address.isDefault)
                    if let errorText {
                        FormErrorText(message: errorText)
                    }
                    Button("Save Address", action: save).buttonStyle(.primary).isLoading(isSaving)
                }
                .padding(Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.ground)
            .navigationTitle(isNew ? "New Address" : "Edit Address")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { DiscardButton(title: "Cancel", hasChanges: hasChanges) }
            }
        }
        .interactiveDismissDisabled(isSaving || hasChanges)
    }

    private var hasChanges: Bool { draft.address != AddressDraft(address.address).address || isDefault != address.isDefault }

    private func save() {
        focus = nil
        if let field = draft.validate() {
            focus = field
            return
        }
        isSaving = true
        errorText = nil
        Task {
            defer { isSaving = false }
            do {
                try await onSave(SavedAddress(id: address.id, address: draft.address, isDefault: isDefault))
                dismiss()
            } catch {
                errorText = AppError(error, log: .app).message
            }
        }
    }
}

#Preview {
    NavigationStack { AddressesView() }.previewEnvironment()
}
