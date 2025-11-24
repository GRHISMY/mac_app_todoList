//
//  TodoStore.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import Foundation
import Combine
import SwiftUI

class TodoStore: ObservableObject {
    @Published var todos: [TodoItem] = []
    @Published var filter: TaskFilter = .all
    @Published var sortOption: SortOption = .completedDate

    private var cancellables = Set<AnyCancellable>()
    private let userDefaultsKey = "SavedTodos"
    private let sortOptionKey = "SortOption"

    // 任务筛选类型
    enum TaskFilter: String, CaseIterable {
        case all = "全部"
        case pending = "未完成"
        case completed = "已完成"
    }

    // 排序选项
    enum SortOption: String, Codable, CaseIterable {
        case createdDate = "创建日期"
        case completedDate = "完成日期"
    }
    
    init() {
        loadSortOption()
        loadTodos()
        setupAutoSave()
    }
    
    // MARK: - 数据持久化
    
    private func loadTodos() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey) {
            do {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                todos = try decoder.decode([TodoItem].self, from: data)
            } catch {
                print("加载待办事项失败：\(error)")
                todos = createDefaultTodos()
            }
        } else {
            todos = createDefaultTodos()
        }
    }

    private func loadSortOption() {
        if let rawValue = UserDefaults.standard.string(forKey: sortOptionKey),
           let option = SortOption(rawValue: rawValue) {
            sortOption = option
        }
    }
    
    private func saveTodos() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(todos)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        } catch {
            print("保存待办事项失败：\(error)")
        }
    }

    private func saveSortOption() {
        UserDefaults.standard.set(sortOption.rawValue, forKey: sortOptionKey)
    }
    
    private func setupAutoSave() {
        // 使用 Combine 监听数据变化，延迟保存避免频繁写入
        $todos
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveTodos()
            }
            .store(in: &cancellables)

        // 监听排序选项变化
        $sortOption
            .sink { [weak self] _ in
                self?.saveSortOption()
            }
            .store(in: &cancellables)
    }
    
    private func createDefaultTodos() -> [TodoItem] {
        return [
            TodoItem(title: "学习SwiftUI拖拽功能"),
            TodoItem(title: "实现任务管理系统"),
            TodoItem(title: "优化用户界面设计"),
            TodoItem(title: "添加数据持久化功能"),
            TodoItem(title: "测试应用性能"),
            TodoItem(title: "编写文档说明"),
            TodoItem(title: "发布应用到App Store"),
            TodoItem(title: "收集用户反馈")
        ]
    }
    
    // MARK: - 任务管理功能
    
    func addTodo(title: String) {
        let newTodo = TodoItem(title: title)
        withAnimation(.spring()) {
            todos.append(newTodo)
        }
    }
    
    func deleteTodo(at offsets: IndexSet) {
        withAnimation(.spring()) {
            for index in offsets {
                todos[index].isDeleted = true
                todos[index].deletedAt = Date()
            }
        }
    }

    func deleteTodo(todo: TodoItem) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        withAnimation(.spring()) {
            todos[index].isDeleted = true
            todos[index].deletedAt = Date()
        }
    }
    
    func toggleCompletion(for todo: TodoItem) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        
        withAnimation(.spring()) {
            todos[index].isCompleted.toggle()
            
            // 管理完成日期
            if todos[index].isCompleted {
                // 标记为已完成时，设置完成日期
                todos[index].completedAt = Date()
                let completedTodo = todos.remove(at: index)
                todos.append(completedTodo)
            } else {
                // 取消完成时，清除完成日期
                todos[index].completedAt = nil
            }
        }
    }
    
    func updateTodo(todo: TodoItem, newTitle: String) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        withAnimation(.easeInOut) {
            todos[index].title = newTitle
        }
    }
    
    func clearCompletedTodos() {
        withAnimation(.spring()) {
            for index in todos.indices {
                if todos[index].isCompleted {
                    todos[index].isDeleted = true
                    todos[index].deletedAt = Date()
                }
            }
        }
    }
    
    // MARK: - 计算属性
    
    var filteredTodos: [TodoItem] {
        let filtered: [TodoItem]

        switch filter {
        case .all:
            // "全部"筛选：只显示未删除的任务
            filtered = todos.filter { !$0.isDeleted }
        case .pending:
            // "未完成"筛选：只显示未完成且未删除的任务
            filtered = todos.filter { !$0.isCompleted && !$0.isDeleted }
        case .completed:
            // "已完成"筛选：显示所有已完成的任务（包括已删除的）
            filtered = todos.filter { $0.isCompleted }
        }

        // 仅在"已完成"筛选项应用排序
        if filter == .completed {
            switch sortOption {
            case .createdDate:
                return filtered.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
            case .completedDate:
                return filtered.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
            }
        }

        // "全部"和"未完成"保持手动拖拽顺序
        return filtered
    }
    
    var completionProgress: Double {
        let activeTodos = todos.filter { !$0.isDeleted }
        guard !activeTodos.isEmpty else { return 0.0 }
        let completedCount = activeTodos.filter { $0.isCompleted }.count
        return Double(completedCount) / Double(activeTodos.count)
    }

    var completedCount: Int {
        todos.filter { $0.isCompleted && !$0.isDeleted }.count
    }

    var totalCount: Int {
        todos.filter { !$0.isDeleted }.count
    }
}
