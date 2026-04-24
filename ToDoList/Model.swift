//
//  Model.swift
//  ToDoList
//
//  Created by Сергей Яковлев on 22.09.2025.
//

import UserNotifications

struct Item: Codable {
    
    var identifier: UUID
    var isDone: Bool
    var text: String
    
    init(identifier: UUID, isDone: Bool, text: String) {
        self.identifier = identifier
        self.isDone = isDone
        self.text = text
    }
    
    enum CodingKeys: CodingKey {
        case isDone
        case text
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.identifier = UUID()
        self.isDone = try container.decode(Bool.self, forKey: .isDone)
        self.text = try container.decode(String.self, forKey: .text)
    }
    
}

class Model {
    
    private var items: [Item]
    
    private(set) var itemsCount: Int
    
    private var _toDoItemsCount: Int = 0
    private(set) var toDoItemsCount: Int {
        get { _toDoItemsCount }
        set {
            _toDoItemsCount = newValue
            if badgePermissionGranted {
                UNUserNotificationCenter.current().setBadgeCount(_toDoItemsCount)
            }
        }
    }
    
    private var badgePermissionGranted: Bool = false
    
    init() {
        if let itemsData = UserDefaults.standard.data(forKey: "items") {
            items = try! JSONDecoder().decode([Item].self, from: itemsData)
        } else {
            items = [
                Item(identifier: UUID(), isDone: false, text: "Купить молоко"),
                Item(identifier: UUID(), isDone: false, text: "Изучить Swift"),
                Item(identifier: UUID(), isDone: false, text: "Прогуляться"),
                Item(identifier: UUID(), isDone: false, text: "Прочитать книгу"),
                Item(identifier: UUID(), isDone: false, text: "Приготовить обед"),
                Item(identifier: UUID(), isDone: false, text: "Порисовать"),
                Item(identifier: UUID(), isDone: false, text: "Послушать музыку"),
                Item(identifier: UUID(), isDone: false, text: "Помедитировать"),
                Item(identifier: UUID(), isDone: false, text: "Попрограммировать"),
                Item(identifier: UUID(), isDone: false, text: "Изучить асану «Собака мордой вниз»"),
                Item(identifier: UUID(), isDone: false, text: "Купить хлеб"),
                Item(identifier: UUID(), isDone: false, text: "Позвонить семье"),
                Item(identifier: UUID(), isDone: false, text: "Позаниматься йогой"),
                Item(identifier: UUID(), isDone: false, text: "Поиграть на пианино"),
                Item(identifier: UUID(), isDone: false, text: "Изучить SwiftUI"),
                Item(identifier: UUID(), isDone: false, text: "Поплавать"),
                Item(identifier: UUID(), isDone: false, text: "Сходить в музей"),
                Item(identifier: UUID(), isDone: false, text: "Поговорить с другом"),
                Item(identifier: UUID(), isDone: false, text: "Поспать")
            ]
        }
        itemsCount = items.count
        toDoItemsCount = items.filter { !$0.isDone }.count
        
        UNUserNotificationCenter.current().requestAuthorization(options: [.badge]) { (granted, error) in
            self.badgePermissionGranted = granted
            if self.badgePermissionGranted {
                UNUserNotificationCenter.current().setBadgeCount(self.toDoItemsCount)
            }
        }
    }
    
    var itemIdentifiers: [UUID] {
        items.map(\.identifier)
    }

    func itemIndex(_ identifier: UUID) -> Int? {
        for (index, item) in items.enumerated() where item.identifier == identifier { return index }
        return nil
    }
    
    func item(at index: Int) -> Item {
        items[index]
    }
    
    private func saveItems() {
        let itemsData = try! JSONEncoder().encode(items)
        UserDefaults.standard.set(itemsData, forKey: "items")
    }
    
    func updateItem(_ newItem: Item, at index: Int) {
        let item = items[index]
        items[index] = newItem
        if !item.isDone && newItem.isDone { toDoItemsCount -= 1 }
        if item.isDone && !newItem.isDone { toDoItemsCount += 1 }
        saveItems()
    }
    
    func insertItem(_ item: Item, at index: Int) {
        items.insert(item, at: index)
        itemsCount += 1
        if !item.isDone { toDoItemsCount += 1 }
        saveItems()
    }
    
    func removeItem(at index: Int) {
        let item = items.remove(at: index)
        itemsCount -= 1
        if !item.isDone { toDoItemsCount -= 1 }
        saveItems()
    }
    
    func moveItem(at sourceIndex: Int, to destinationIndex: Int) {
        if sourceIndex == destinationIndex { return }
        let item = items.remove(at: sourceIndex)
        items.insert(item, at: destinationIndex)
        saveItems()
    }
    
}
