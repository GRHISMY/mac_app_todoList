//
//  TodoItem.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import Foundation

struct TodoItem: Identifiable, Codable {
    let id: UUID
    var title: String
    var isCompleted: Bool
    var createdAt: Date?
    var completedAt: Date?
    var isDeleted: Bool
    var deletedAt: Date?

    init(title: String, isCompleted: Bool = false, createdAt: Date? = nil, completedAt: Date? = nil, isDeleted: Bool = false, deletedAt: Date? = nil) {
        self.id = UUID()
        self.title = title
        self.isCompleted = isCompleted
        // 自动设置创建日期
        self.createdAt = createdAt ?? Date()
        self.completedAt = completedAt
        self.isDeleted = isDeleted
        self.deletedAt = deletedAt
    }

    // 格式化日期显示
    func formattedCreatedDate() -> String? {
        guard let date = createdAt else { return nil }
        return DateFormatter.todoDateFormatter.string(from: date)
    }

    func formattedCompletedDate() -> String? {
        guard let date = completedAt else { return nil }
        return DateFormatter.todoDateFormatter.string(from: date)
    }

    func formattedDeletedDate() -> String? {
        guard let date = deletedAt else { return nil }
        return DateFormatter.todoDateFormatter.string(from: date)
    }
}

// MARK: - DateFormatter 扩展
extension DateFormatter {
    static let todoDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        formatter.locale = Locale.current
        return formatter
    }()
}
