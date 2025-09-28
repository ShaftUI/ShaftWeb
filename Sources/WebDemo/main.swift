import JavaScriptKit
import Observation
import Shaft
import ShaftWeb

let todoList = TodoList()

setup()

runApp(
    TodoAppView()
)

/// Main application view that displays the complete todo application interface
final class TodoAppView: StatelessWidget {
    func build(context: any BuildContext) -> any Widget {
        Column(crossAxisAlignment: .start, spacing: 20) {
            TodoHeader()
            Expanded {
                TodoListView()
            }
            TodoAddForm()
        }
        .todoPanel()
        .appContainer()
    }
}

/// Scrollable view that displays all todo items or an empty state message
final class TodoListView: StatelessWidget {
    func build(context: any BuildContext) -> any Widget {
        SingleChildScrollView {
            Column(spacing: 16) {
                if todoList.items.isEmpty {
                    TodoEmptyState()
                } else {
                    for item in todoList.items {
                        TodoItem(item: item)
                    }
                }
            }
        }
    }
}

// MARK: - Component Widgets

/// Header view displaying the application title
final class TodoHeader: StatelessWidget {
    func build(context: any BuildContext) -> any Widget {
        Text("Todo")
            .textStyle(
                TextStyle(
                    color: TodoStyles.primaryText,
                    fontSize: 20,
                    fontWeight: .w600
                )
            )
    }
}

/// Empty state view shown when there are no todo items
final class TodoEmptyState: StatelessWidget {
    func build(context: any BuildContext) -> any Widget {
        Column(crossAxisAlignment: .center, spacing: 8) {
            Text("You're all caught up")
                .textStyle(
                    TextStyle(
                        color: TodoStyles.primaryText,
                        fontSize: 18,
                        fontWeight: .w600
                    )
                )
            Text("Add a task to get started.")
                .textStyle(
                    TextStyle(
                        color: TodoStyles.mutedText,
                        fontSize: 15
                    )
                )
        }
        .emptyStateCard()
    }
}

/// Individual todo item view that displays item details and handles completion toggle
final class TodoItem: StatelessWidget {
    init(item: TodoList.Item) {
        self.item = item
    }

    let item: TodoList.Item

    func build(context: any BuildContext) -> any Widget {
        Column(crossAxisAlignment: .start, spacing: 6) {
            Text(item.title)
                .textStyle(
                    TextStyle(
                        color: TodoStyles.primaryText,
                        fontSize: 18,
                        fontWeight: .w600
                    )
                )
            Text(item.completed ? "Completed" : "Pending")
                .textStyle(
                    TextStyle(
                        color: TodoStyles.mutedText,
                        fontSize: 14
                    )
                )
        }
        .todoItemCard()
        .gesture(
            onTap: {
                self.item.completed.toggle()
            }
        )
        .cursor(.system(.click))
    }
}

/// Form widget for adding new todo items with text input and add button
final class TodoAddForm: StatefulWidget {
    func createState() -> some State<TodoAddForm> {
        TodoAddFormState()
    }
}

/// State management for the todo add form, handling text input and submission
final class TodoAddFormState: State<TodoAddForm> {
    var controller = TextEditingController()

    override func initState() {
        controller.text = "Task 1"
    }

    override func build(context: any BuildContext) -> any Widget {
        Row(spacing: 16) {
            Expanded {
                TextField(
                    controller: controller,
                    placeholder: "Add a task"
                )
            }

            Button {
                let text = self.controller.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                todoList.add(TodoList.Item(title: text, completed: false))
                self.controller.text = ""
            } child: {
                Text("Add")
                    .textStyle(
                        TextStyle(
                            color: TodoStyles.accentOnPrimary,
                            fontSize: 16,
                            fontWeight: .w600
                        )
                    )
            }
        }
    }
}

// MARK: - Styling Extensions

extension Widget {
    func appContainer() -> some Widget {
        self
            .padding(EdgeInsets.symmetric(vertical: 40))
            .background(TodoStyles.appBackground)
    }

    func todoPanel() -> some Widget {
        self
            .padding(EdgeInsets.symmetric(vertical: 32, horizontal: 28))
            .boxDecoration(
                color: TodoStyles.panelBackground,
                borderRadius: TodoStyles.panelRadius,
            )
            .padding(EdgeInsets.symmetric(horizontal: 24))
    }

    func emptyStateCard() -> some Widget {
        self
            .padding(EdgeInsets.symmetric(vertical: 32, horizontal: 24))
            .horizontalExpand()
            .boxDecoration(
                color: TodoStyles.itemBackground,
                border: Border.all(color: TodoStyles.subtleBorder, width: 1),
                borderRadius: TodoStyles.itemRadius
            )
    }

    func todoItemCard() -> some Widget {
        self
            .padding(EdgeInsets.symmetric(vertical: 18, horizontal: 20))
            .horizontalExpand()
            .boxDecoration(
                color: TodoStyles.itemBackground,
                border: Border.all(color: TodoStyles.subtleBorder, width: 1),
                borderRadius: TodoStyles.itemRadius
            )
    }
}
