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
    
    private var cancellables = Set<AnyCancellable>()
    private let userDefaultsKey = "SavedTodos"
    
    // 任务筛选类型
    enum TaskFilter: String, CaseIterable {
        case all = "全部"
        case pending = "未完成"
        case completed = "已完成"
    }
    
    init() {
        loadTodos()
        setupAutoSave()
    }
    
    // MARK: - 数据持久化
    
    private func loadTodos() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey) {
            do {
                let decoder = JSONDecoder()
                todos = try decoder.decode([TodoItem].self, from: data)
            } catch {
                print("加载待办事项失败：\(error)")
                todos = createDefaultTodos()
            }
        } else {
            todos = createDefaultTodos()
        }
    }
    
    private func saveTodos() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(todos)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        } catch {
            print("保存待办事项失败：\(error)")
        }
    }
    
    private func setupAutoSave() {
        // 使用 Combine 监听数据变化，延迟保存避免频繁写入
        $todos
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveTodos()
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
            todos.remove(atOffsets: offsets)
        }
    }
    
    func deleteTodo(todo: TodoItem) {
        withAnimation(.spring()) {
            todos.removeAll { $0.id == todo.id }
        }
    }
    
    func toggleCompletion(for todo: TodoItem) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        
        withAnimation(.spring()) {
            todos[index].isCompleted.toggle()
            
            // 如果任务完成，移动到列表底部
            if todos[index].isCompleted {
                let completedTodo = todos.remove(at: index)
                todos.append(completedTodo)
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
            todos.removeAll { $0.isCompleted }
        }
    }
    
    // MARK: - 计算属性
    
    var filteredTodos: [TodoItem] {
        switch filter {
        case .all:
            return todos
        case .pending:
            return todos.filter { !$0.isCompleted }
        case .completed:
            return todos.filter { $0.isCompleted }
        }
    }
    
    var completionProgress: Double {
        guard !todos.isEmpty else { return 0.0 }
        let completedCount = todos.filter { $0.isCompleted }.count
        return Double(completedCount) / Double(todos.count)
    }
    
    var completedCount: Int {
        todos.filter { $0.isCompleted }.count
    }
    
    var totalCount: Int {
        todos.count
    }
}
