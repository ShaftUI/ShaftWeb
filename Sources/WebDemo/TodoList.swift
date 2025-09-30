import Observation

/// Observable data model for managing a collection of todo items
@Observable
final class TodoList {
    /// Individual todo item with title and completion status
    @Observable
    class Item {
        init(title: String, completed: Bool) {
            self.title = title
            self.completed = completed
        }

        var title: String
        var completed: Bool
    }

    var items: [Item] = []

    func add(_ item: Item) {
        items.append(item)
    }

    func remove(_ item: Item) {
        items.removeAll { $0.title == item.title }
    }
}
