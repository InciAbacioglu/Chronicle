import SwiftUI

struct BookSearchView: View {
    @State private var vm = BookSearchViewModel()
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var booksVM = BooksViewModel()
    @State private var addedIDs: Set<String> = []
    @State private var showScanner = false
    @State private var showManual = false

    var body: some View {
        NavigationStack {
            Group {
                if let message = vm.errorMessage {
                    EmptyStateView(
                        icon: "wifi.exclamationmark", title: "Search didn't work", message: message,
                        accentColor: ChronicleColors.books,
                        actionLabel: "Add by hand", action: { showManual = true })
                } else if vm.results.isEmpty && vm.hasSearched && !vm.isSearching {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: "No results for “\(vm.query)”",
                        message: "Try a different title, author, or ISBN.",
                        accentColor: ChronicleColors.books,
                        actionLabel: "Add by hand",
                        action: { showManual = true }
                    )
                } else if vm.results.isEmpty && !vm.hasSearched {
                    searchHint
                } else {
                    resultsList
                }
            }
            .navigationTitle("Add a Book")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $vm.query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Title, author, or ISBN")
            .onChange(of: vm.query) { vm.onQueryChange() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showScanner = true
                    } label: {
                        Image(systemName: "barcode.viewfinder")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(ChronicleColors.books)
                    }
                }
            }
            .overlay {
                if vm.isSearching && vm.results.isEmpty {
                    searchingOverlay
                }
            }
            .sheet(isPresented: $showManual) {
                ManualBookSheet(title: vm.query) { book in
                    try? booksVM.save(book, context: context)
                    dismiss()
                }
            }
            .fullScreenCover(isPresented: $showScanner) {
                ISBNScannerView { isbn in
                    vm.query = isbn
                    vm.onQueryChange()
                }
            }
        }
    }

    // MARK: - Search hint
    private var searchHint: some View {
        VStack(spacing: ChronicleSpacing.xl2) {
            Spacer()

            VStack(spacing: ChronicleSpacing.xl) {
                Image(systemName: "book.closed")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(ChronicleColors.books)

                VStack(spacing: ChronicleSpacing.s) {
                    Text("Search for a book")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                    Text("Search by title, author, or scan the barcode on the back cover.")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Scan CTA
                Button {
                    showScanner = true
                } label: {
                    Label("Scan ISBN", systemImage: "barcode.viewfinder")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, ChronicleSpacing.xl)
                        .padding(.vertical, ChronicleSpacing.m)
                        .background(ChronicleColors.books, in: Capsule())
                }
                .buttonStyle(.plain)

                Button("Add by hand") { showManual = true }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(ChronicleColors.books)
            }

            Spacer()
        }
        .padding(ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Results list
    private var resultsList: some View {
        List {
            ForEach(vm.results) { item in
                BookSearchResultRow(
                    item: item,
                    isAdded: addedIDs.contains(item.id)
                ) {
                    addBook(item)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .onAppear {
                    if item.id == vm.results.last?.id {
                        Task { await vm.loadMore() }
                    }
                }
            }

            if vm.isSearching {
                HStack { Spacer(); ProgressView(); Spacer() }
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Loading overlay
    private var searchingOverlay: some View {
        VStack(spacing: ChronicleSpacing.m) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(ChronicleColors.books)
            Text("Searching…")
                .font(ChronicleTypography.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Add book
    private func addBook(_ item: GoogleBookItem) {
        let book = item.toBook()
        try? booksVM.save(book, context: context)
        addedIDs.insert(item.id)
        ChronicleAnimations.notification(.success)
    }
}

// MARK: - Adding a book by hand
private struct ManualBookSheet: View {
    @State var title: String
    let onSave: (Book) -> Void
    @State private var author = ""
    @State private var pages = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Author", text: $author)
                TextField("Pages (optional)", text: $pages).keyboardType(.numberPad)
            }
            .navigationTitle("New Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let count = Int(pages).flatMap { $0 > 0 ? $0 : nil }
                        onSave(Book(title: title.trimmingCharacters(in: .whitespaces),
                                    authors: author.isBlank ? [] : [author], pageCount: count))
                        dismiss()
                    }
                    .disabled(title.isBlank)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Search Result Row
struct BookSearchResultRow: View {
    let item: GoogleBookItem
    let isAdded: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Cover
            AsyncImage(url: URL(string: item.volumeInfo.imageLinks?.httpsThumbail ?? "")) { phase in
                switch phase {
                case .success(let img):
                    img.resizable().scaledToFill()
                default:
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(ChronicleColors.books.opacity(0.1))
                        .overlay(Image(systemName: "book.closed").foregroundStyle(ChronicleColors.books))
                }
            }
            .frame(width: 48, height: 68)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(item.volumeInfo.title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(2)

                if let authors = item.volumeInfo.authors, !authors.isEmpty {
                    Text(authors.joined(separator: ", "))
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                let year = item.volumeInfo.publishedDate.map { String($0.prefix(4)) }
                let details = [item.volumeInfo.pageCount.map { "\($0) pages" }, year].compactMap { $0 }
                if !details.isEmpty {
                    Text(details.joined(separator: " · "))
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            // Add button
            Button(action: onAdd) {
                Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(isAdded ? .green : ChronicleColors.books)
                    .scaleEffect(isAdded ? 1.1 : 1)
                    .animation(ChronicleAnimations.springBouncy, value: isAdded)
            }
            .buttonStyle(.plain)
            .disabled(isAdded)
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}
