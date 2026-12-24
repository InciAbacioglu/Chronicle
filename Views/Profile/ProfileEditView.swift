import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Profile Edit Sheet
struct ProfileEditView: View {
    let profile: UserProfile

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @Environment(AppState.self)  private var appState

    @State private var displayName: String
    @State private var username: String
    @State private var bio: String
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var avatarData: Data?
    @State private var isSaving = false
    @State private var showUsernameError = false

    init(profile: UserProfile) {
        self.profile  = profile
        _displayName  = State(initialValue: profile.displayName)
        _username     = State(initialValue: profile.username)
        _bio          = State(initialValue: profile.bio)
        _avatarData   = State(initialValue: profile.avatarData)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {

                    // MARK: Avatar
                    VStack(spacing: ChronicleSpacing.m) {
                        ZStack(alignment: .bottomTrailing) {
                            AvatarView(
                                name: displayName.isEmpty ? "?" : displayName,
                                imageData: avatarData,
                                size: 100
                            )

                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                ZStack {
                                    Circle()
                                        .fill(appState.accentColor)
                                        .frame(width: 30, height: 30)
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                            }
                            .offset(x: 2, y: 2)
                        }

                        if avatarData != nil {
                            Button {
                                ChronicleAnimations.impact(.light)
                                withAnimation { avatarData = nil }
                            } label: {
                                Text("Remove Photo")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                    .padding(.top, ChronicleSpacing.m)

                    // MARK: Name & username
                    VStack(spacing: ChronicleSpacing.m) {
                        profileField(
                            icon: "person.fill",
                            placeholder: "Display name",
                            text: $displayName
                        )

                        if Features.accounts {
                            profileField(
                                icon: "at",
                                placeholder: "Username",
                                text: $username,
                                isLowercase: true
                            )
                        }

                        if showUsernameError {
                            Text("Username can only contain letters, numbers, and underscores.")
                                .font(.system(size: 12))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                        }
                    }

                    // MARK: Bio
                    VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                        Text("Bio").sectionHeader()
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                        TextEditor(text: $bio)
                            .frame(minHeight: 80, maxHeight: 140)
                            .padding(ChronicleSpacing.m)
                            .background(Color(uiColor: .secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                            .overlay(alignment: .topTrailing) {
                                Text("\(bio.count)/150")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, ChronicleSpacing.xl)
                                    .padding(.trailing, ChronicleSpacing.xl)
                            }
                            .onChange(of: bio) {
                                if bio.count > 150 { bio = String(bio.prefix(150)) }
                            }
                    }

                    Spacer(minLength: ChronicleSpacing.xl4)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(isSaving || displayName.isBlank || username.isBlank)
                }
            }
        }
        .onChange(of: selectedPhoto) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    withAnimation { avatarData = data }
                }
            }
        }
    }

    // MARK: - Field
    private func profileField(
        icon: String,
        placeholder: String,
        text: Binding<String>,
        isLowercase: Bool = false
    ) -> some View {
        HStack(spacing: ChronicleSpacing.m) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(appState.accentColor)
                .frame(width: 20)

            TextField(placeholder, text: text)
                .font(.system(size: 16))
                .autocorrectionDisabled()
                .onChange(of: text.wrappedValue) { _, val in
                    if isLowercase { text.wrappedValue = val.lowercased() }
                }
        }
        .padding(ChronicleSpacing.l)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Save
    private func save() {
        let clean = username.trimmingCharacters(in: .whitespaces)
        let validChars = CharacterSet.alphanumerics.union(.init(charactersIn: "_"))
        guard clean.unicodeScalars.allSatisfy({ validChars.contains($0) }) else {
            withAnimation { showUsernameError = true }
            return
        }

        isSaving = true
        ChronicleAnimations.impact(.medium)

        profile.displayName = displayName.trimmingCharacters(in: .whitespaces)
        profile.username    = clean
        profile.bio         = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.avatarData  = avatarData

        try? context.save()
        ChronicleAnimations.notification(.success)
        dismiss()
    }
}
