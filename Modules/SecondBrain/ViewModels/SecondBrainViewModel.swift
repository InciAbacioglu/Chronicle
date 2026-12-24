import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class SecondBrainViewModel {

    // MARK: - Library state
    var items: [BrainItem] = []
    var searchQuery = ""
    var typeFilter: BrainItemType? = nil

    // MARK: - Add form
    var formTitle    = ""
    var formContent  = ""
    var formURL      = ""
    var formTagsText = ""
    var formType: BrainItemType = .note

    // MARK: - Computed
    var pinned: [BrainItem] {
        items.filter { $0.isPinned && !$0.isArchived }
    }

    var filtered: [BrainItem] {
        items.filter { item in
            guard !item.isArchived else { return false }
            let matchesType  = typeFilter == nil || item.itemType == typeFilter
            let matchesQuery = searchQuery.isBlank ||
                               item.title.localizedCaseInsensitiveContains(searchQuery) ||
                               (item.content?.localizedCaseInsensitiveContains(searchQuery) ?? false) ||
                               item.tags.contains { $0.localizedCaseInsensitiveContains(searchQuery) }
            return matchesType && matchesQuery
        }
    }

    var totalCount: Int { items.filter { !$0.isArchived }.count }

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            // `Bool` isn't sortable in a SortDescriptor, so pinned items are moved up in memory.
            let recent = try context.fetch(
                FetchDescriptor<BrainItem>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
            )
            items = recent.filter(\.isPinned) + recent.filter { !$0.isPinned }
        } catch { print("SecondBrain load error:", error) }
    }

    // MARK: - Save
    func save(context: ModelContext) throws {
        let tags = formTagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let item = BrainItem(
            type: formType,
            title: formTitle,
            content: formContent.isBlank ? nil : formContent,
            url: formURL.isBlank ? nil : formURL.trimmingCharacters(in: .whitespaces),
            tags: tags
        )
        context.insert(item)

        // Timeline event
        let event = TimelineEvent(
            sourceModuleID: "brain",
            sourceEntityID: item.id,
            eventType: .brainItem,
            title: formTitle,
            subtitle: formType.label
        )
        context.insert(event)

        try context.save()
        clearForm()
        load(context: context)
        ChronicleAnimations.notification(.success)

        // XP + quest tracking
        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            XPService.shared.award(.brainItemAdded, to: profile, context: context)
        }
        DailyQuestService.shared.trackProgress(type: "brain_capture", context: context)
    }

    func clearForm() {
        formTitle = ""; formContent = ""; formURL = ""
        formTagsText = ""; formType = .note
    }

    // MARK: - CRUD
    func togglePin(_ item: BrainItem, context: ModelContext) throws {
        item.isPinned  = !item.isPinned
        item.updatedAt = .now
        try context.save()
        load(context: context)
    }

    func toggleFavorite(_ item: BrainItem, context: ModelContext) throws {
        item.isFavorite = !item.isFavorite
        item.updatedAt  = .now
        try context.save()
        load(context: context)
    }

    func archive(_ item: BrainItem, context: ModelContext) throws {
        item.archivedAt = .now
        item.updatedAt  = .now
        try context.save()
        load(context: context)
    }

    func delete(_ item: BrainItem, context: ModelContext) throws {
        context.deleteTimelineEvents(for: item.id)
        context.delete(item)
        try context.save()
        load(context: context)
    }
}
