//
//  CreateAccountView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI

struct CreateAccountView: View {
    @Environment(\.toast) private var toast
    @Environment(Router.self) var router
    @Environment(AuthCoordinator.self) private var auth
    
    @State private var vm = CreateAccountViewModel()
    
    @FocusState private var focusedField: CreateAccountViewModel.Field?
    
    var body: some View {
            ZStack(alignment: .top) {
                Color.ground.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            Text("Create\nAccount")
                                .font(.screenTitle)
                            Spacer()
                            ImagePickerWithCrop(finalImage: $vm.profileImage)
                        }
                        VStack(spacing: 15) {
                            FormField(
                                label: "Name",
                                text: $vm.name,
                                kind: .name,
                                error: .constant(""),
                                focus: $focusedField,
                                field: .name
                            )
                            .submitLabel(.next)
                            .onSubmit { focusedField = .email }
                            
                            FormField(
                                label: "Email",
                                text: $vm.email,
                                kind: .email,
                                error: $vm.emailError,
                                focus: $focusedField,
                                field: .email
                            )
                            .submitLabel(.next)
                            .onChange(of: vm.email) { _, _ in
                                vm.resetErrors()
                            }
                            .onSubmit { focusedField = .password }
                            
                            FormField(
                                label: "Password",
                                text: $vm.password,
                                kind: .password(validatesStrength: true),
                                error: $vm.passwordError,
                                focus: $focusedField,
                                field: .password
                            )
                            .submitLabel(.done)
                            .onSubmit { submit() }
                        }
                        Button("Done", action: submit)
                            .buttonStyle(.primary)
                            .isLoading(vm.state.isLoading)
                        Button("Cancel") {
                            router.pop()
                        }
                        .buttonStyle(.tertiary)
                        .disabled(vm.state.isLoading)
                    }
                    .padding(.horizontal)
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .scrollDismissesKeyboard(.interactively)
            if vm.state.isLoading {
                ProgressInWorkView(val: true)
            }
        }
    }

    private func submit() {
        focusedField = nil
        Task {
            switch await vm.submit(using: auth) {
            case .signedIn:
                toast("Account created successfully", type: .success)
                // "Confirm email" is off in Supabase, so there is nothing to verify.
                router.replaceWith(.welcome)
            case .mustConfirmEmail:
                toast("Account created successfully", type: .success)
                router.showOnTopOfRoot(.verifyEmail)
            case nil:
                focusedField = vm.fieldToFix
                toast.failure(vm.state)
            }
        }
    }
}

#Preview {
    CreateAccountView().previewEnvironment()
}
