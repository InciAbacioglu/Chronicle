import SwiftUI
import SwiftData

struct SecondBrainHomeView: View {
    @State private var vm = SecondBrainViewModel()
    @Environment(\.modelContext) private var context
    @State private var showAdd = false
    @State private var selectedItem: BrainItem? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    // Search bar
                    searchBar
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                    // Type filter
                    typeFilterRow
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                    // Pinned
                    if !vm.pinned.isEmpty && vm.typeFilter == nil && vm.searchQuery.isBlank {
                        pinnedSection
                    }

                    // Main list
                    mainContent

                    Spacer(minLength: 90)
                }
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Second Brain")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAdd = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(ChronicleColors.brain)
                    }
                }
            }
            .sheet(isPresented: $showAdd, onDismiss: { vm.load(context: context) }) {
                AddBrainItemSheet(vm: vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .sheet(item: $selectedItem) { item in
                BrainItemDetailSheet(item: item, vm: vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
                    .onDisappear { vm.load(context: context) }
            }
            .onAppear { vm.load(context: context) }
        }
    }

    // MARK: - Search bar
    private var searchBar: some View {
        HStack(spacing: ChronicleSpacing.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search notes, links, ideas…", text: $vm.searchQuery)
                .font(.system(size: 16))
                .autocorrectionDisabled()
            if !vm.searchQuery.isEmpty {
                Button { vm.searchQuery = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, ChronicleSpacing.m)
        .padding(.vertical, 10)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Type filter
    private var typeFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ChronicleSpacing.s) {
                typeChip(nil, label: "All", icon: "square.grid.2x2")
                ForEach(BrainItemType.allCases) { type in
                    typeChip(type, label: type.label, icon: type.icon)
                }
            }
        }
    }

    @ViewBuilder
    private func typeChip(_ type: BrainItemType?, label: String, icon: String) -> some View {
        let selected = vm.typeFilter == type
        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) { vm.typeFilter = type }
        } label: {
            Label(label, systemImage: icon)
                .font(.system(size: 13, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.white : Color.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? ChronicleColors.brain : Color(uiColor: .systemFill),
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Pinned section
    private var pinnedSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Pinned").sectionHeader()
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.m) {
                    ForEach(vm.pinned) { item in
                        PinnedBrainCard(item: item)
                            .onTapGesture { selectedItem = item }
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
        }
    }

    // MARK: - Main content
    @ViewBuilder
    private var mainContent: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            if !vm.searchQuery.isBlank {
                HStack {
                    Text("Results for “\(vm.searchQuery)”").sectionHeader()
                    Spacer()
                    Text("\(vm.filtered.count)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.quaternary)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            } else {
                Text(vm.typeFilter == nil ? "All Items" : (vm.typeFilter?.label ?? "Items")).sectionHeader()
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }

            if vm.filtered.isEmpty {
                EmptyStateView(
                    icon: "lightbulb",
                    title: "Nothing here yet",
                    message: vm.typeFilter != nil
                        ? "Add a \(vm.typeFilter!.label.lowercased()) to get started."
                        : "Capture notes, links, ideas, and quotes — your second brain.",
                    accentColor: ChronicleColors.brain,
                    actionLabel: "Add Item",
                    action: { showAdd = true }
                )
            } else {
                LazyVStack(spacing: ChronicleSpacing.s) {
                    ForEach(vm.filtered) { item in
                        BrainItemRow(item: item) {
                            try? vm.togglePin(item, context: context)
                        }
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                        .onTapGesture { selectedItem = item }
                        .slideIn()
                        .contextMenu {
                            Button {
                                try? vm.togglePin(item, context: context)
                            } label: {
                                Label(item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash" : "pin")
                            }
                            Button {
                                try? vm.toggleFavorite(item, context: context)
                            } label: {
                                Label(item.isFavorite ? "Unfavorite" : "Favorite",
                                      systemImage: item.isFavorite ? "heart.slash" : "heart")
                            }
                            Divider()
                            Button(role: .destructive) {
                                try? vm.delete(item, context: context)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Pinned Card
private struct PinnedBrainCard: View {
    let item: BrainItem

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
            HStack {
                Image(systemName: item.itemType.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ChronicleColors.brain)
                Spacer()
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(ChronicleColors.brain.opacity(0.5))
            }

            Text(item.title)
                .font(.system(size: 14, weight: .semibold))
                .lineLimit(2)

            if let preview = item.preview {
                Text(preview)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Text(item.updatedAt.relativeLabel)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
        .padding(ChronicleSpacing.cardPadding)
        .frame(width: 160, height: 140)
        .background(
            RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                        .stroke(ChronicleColors.brain.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Brain Item Row
private struct BrainItemRow: View {
    let item: BrainItem
    let onPin: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Type icon
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(ChronicleColors.brain.opacity(0.1))
                    .frame(width: 40, height: 40)
                Image(systemName: item.itemType.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(ChronicleColors.brain)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(item.title)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                    if item.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.pink)
                    }
                }

                if let preview = item.preview {
                    Text(preview)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if !item.tags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(item.tags.prefix(3), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(ChronicleColors.brain)
                        }
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(item.updatedAt.relativeLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                if item.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(ChronicleColors.brain.opacity(0.6))
                }
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Brain Item Detail Sheet
private struct BrainItemDetailSheet: View {
    let item: BrainItem
    let vm: SecondBrainViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var editTitle = ""
    @State private var editContent = ""
    @State private var isEditing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    // Type badge
                    Label(item.itemType.label, systemImage: item.itemType.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ChronicleColors.brain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(ChronicleColors.brain.opacity(0.1), in: Capsule())

                    if isEditing {
                        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                            TextField("Title", text: $editTitle)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                            TextEditor(text: $editContent)
                                .font(.system(size: 15))
                                .frame(minHeight: 200)
                        }
                    } else {
                        Text(item.title)
                            .font(.system(size: 22, weight: .bold, design: .rounded))

                        if let content = item.content {
                            Text(content)
                                .font(.system(size: 15))
                                .foregroundStyle(.secondary)
                                .lineSpacing(4)
                        }

                        if let url = item.url {
                            Link(destination: URL(string: url) ?? URL(string: "https://")!) {
                                Label(url, systemImage: "link")
                                    .font(.system(size: 13))
                                    .foregroundStyle(ChronicleColors.brain)
                                    .lineLimit(1)
                            }
                        }

                        if !item.tags.isEmpty {
                            HStack(spacing: ChronicleSpacing.s) {
                                ForEach(item.tags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(ChronicleColors.brain)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(ChronicleColors.brain.opacity(0.1), in: Capsule())
                                }
                            }
                        }
                    }

                    Text("Added \(item.createdAt.relativeLabel)")
                        .font(.system(size: 12))
                        .foregroundStyle(.quaternary)
                }
                .padding(ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(item.itemType.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isEditing {
                        Button("Save") {
                            item.title = editTitle
                            item.content = editContent.isEmpty ? nil : editContent
                            item.updatedAt = .now
                            try? context.save()
                            isEditing = false
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(ChronicleColors.brain)
                    } else {
                        Button {
                            editTitle   = item.title
                            editContent = item.content ?? ""
                            isEditing   = true
                        } label: {
                            Image(systemName: "pencil")
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Add Brain Item Sheet
struct AddBrainItemSheet: View {
    @Bindable var vm: SecondBrainViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Type") {
                    Picker("Type", selection: $vm.formType) {
                        ForEach(BrainItemType.allCases) { type in
                            Label(type.label, systemImage: type.icon).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Content") {
                    TextField("Title", text: $vm.formTitle)
                        .font(.system(size: 16))
                    if vm.formType == .link {
                        TextField("URL", text: $vm.formURL)
                            .keyboardType(.URL)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    } else {
                        TextField("Content (optional)", text: $vm.formContent, axis: .vertical)
                            .lineLimit(3...)
                    }
                }

                Section("Tags") {
                    TextField("tag1, tag2, tag3", text: $vm.formTagsText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
            }
            .navigationTitle("New \(vm.formType.label)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { vm.clearForm(); dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? vm.save(context: context)
                        dismiss()
                    }
                    .disabled(vm.formTitle.isBlank)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
