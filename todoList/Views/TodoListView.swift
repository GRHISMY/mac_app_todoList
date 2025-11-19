//
//  TodoListView.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import SwiftUI

struct TodoListView: View {
    @EnvironmentObject var todoStore: TodoStore
    @State private var newTodoTitle = ""
    @State private var editingTodo: TodoItem?
    @State private var editingText = ""
    
    // 拖拽状态管理
    @State private var draggingItem: TodoItem?
    @State private var dragPosition: CGPoint = .zero
    @State private var insertionIndex: Int?
    @State private var itemPositions: [UUID: CGRect] = [:]
    @State private var isLayoutReady = false
    @State private var forceUpdate = false
    
    private let rowHeight: CGFloat = 60
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            filterView
            
            ZStack {
                todoListView
                
                // 浮动拖拽元素
                if let dragging = draggingItem {
                    TodoRowView(
                        todo: dragging,
                        isEditing: .constant(false),
                        editingText: .constant(""),
                        onToggleCompletion: { _ in },
                        onDelete: { _ in },
                        onEdit: { _ in },
                        onEndEditing: { _ in }
                    )
                    .frame(width: 450, height: rowHeight)
                    .opacity(0.95)
                    .shadow(color: .black.opacity(0.2), radius: 15, x: 0, y: 8)
                    .scaleEffect(1.05)
                    .position(dragPosition)
                    .zIndex(1000)
                    .allowsHitTesting(false)
                }
            }
            
            Spacer()
        }
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                if !self.isLayoutReady {
                    self.isLayoutReady = true
                }
            }
        }
    }
    
    // MARK: - 顶部标题栏
    private var headerView: some View {
        VStack(spacing: 12) {
            Text("TodoList")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            // 添加新任务输入框
            HStack(spacing: 8) {
                TextField("添加新任务...", text: $newTodoTitle)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .onSubmit {
                        addNewTodo()
                    }
                
                Button(action: addNewTodo) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                }
                .disabled(newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .padding(.horizontal)
        .padding(.top)
    }
    
    // MARK: - 筛选器视图
    private var filterView: some View {
        HStack {
            Text("显示：")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Picker("筛选", selection: $todoStore.filter) {
                ForEach(TodoStore.TaskFilter.allCases, id: \.self) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            
            Spacer()
            
            Text("\(todoStore.completedCount)/\(todoStore.totalCount) 已完成")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
    
    // MARK: - 任务列表视图
    private var todoListView: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(Array(todoStore.filteredTodos.enumerated()), id: \.element.id) { index, todo in
                    // 只显示未被拖拽的项目
                    if draggingItem?.id != todo.id {
                        VStack(spacing: 0) {
                            // 在指定位置显示占位符
                            if insertionIndex == index {
                                placeholderView
                            }
                            
                            TodoRowView(
                                todo: todo,
                                isEditing: Binding(
                                    get: { editingTodo?.id == todo.id },
                                    set: { _ in }
                                ),
                                editingText: $editingText,
                                onToggleCompletion: { todoStore.toggleCompletion(for: $0) },
                                onDelete: { todoStore.deleteTodo(todo: $0) },
                                onEdit: startEditing,
                                onEndEditing: endEditing
                            )
                            .frame(height: rowHeight)
                            .background(
                                GeometryReader { geo in
                                    Color.clear.preference(
                                        key: PositionPreferenceKey.self,
                                        value: [todo.id: geo.frame(in: .global)]
                                    )
                                }
                            )
                            .simultaneousGesture(
                                DragGesture(minimumDistance: 5, coordinateSpace: .global)
                                    .onChanged { value in
                                        handleDragChanged(todo: todo, value: value)
                                    }
                                    .onEnded { _ in
                                        handleDragEnded()
                                    }
                            )
                        }
                    }
                }
                
                // 在列表末尾显示占位符
                if insertionIndex == todoStore.filteredTodos.count {
                    placeholderView
                }
            }
            .padding()
            .onPreferenceChange(PositionPreferenceKey.self) { positions in
                self.itemPositions = positions
                if !positions.isEmpty && !self.isLayoutReady {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        self.isLayoutReady = true
                    }
                }
            }
        }
    }
    
    // MARK: - 占位符视图
    private var placeholderView: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Color.gray.opacity(0.15))
            .frame(height: rowHeight)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 4]))
                    .foregroundColor(.gray.opacity(0.4))
            )
            .overlay(
                Text("放置到这里")
                    .font(.caption)
                    .foregroundColor(.gray.opacity(0.6))
            )
            .animation(.easeInOut(duration: 0.2), value: insertionIndex)
    }
    
    // MARK: - 拖拽处理方法
    
    private func handleDragChanged(todo: TodoItem, value: DragGesture.Value) {
        guard isLayoutReady else { return }
        
        DispatchQueue.main.async {
            self.draggingItem = todo
            self.dragPosition = value.location
            self.forceUpdate.toggle()
            
            self.calculateInsertionIndex(at: value.location)
        }
    }
    
    private func calculateInsertionIndex(at location: CGPoint) {
        let currentTodos = todoStore.filteredTodos
        
        guard !itemPositions.isEmpty else {
            if let dragging = draggingItem,
               let currentIndex = currentTodos.firstIndex(where: { $0.id == dragging.id }) {
                insertionIndex = currentIndex
            } else {
                insertionIndex = 0
            }
            return
        }

        var closestIndex = 0
        var minDistance = CGFloat.infinity
        var foundValidPosition = false

        for (index, todo) in currentTodos.enumerated() {
            guard let rect = itemPositions[todo.id] else { continue }

            foundValidPosition = true
            let itemMidY = rect.midY
            let distance = abs(location.y - itemMidY)

            if distance < minDistance {
                minDistance = distance

                if location.y < itemMidY {
                    closestIndex = index
                } else {
                    closestIndex = index + 1
                }
            }
        }

        guard foundValidPosition else {
            if let dragging = draggingItem,
               let currentIndex = currentTodos.firstIndex(where: { $0.id == dragging.id }) {
                insertionIndex = currentIndex
            } else {
                insertionIndex = 0
            }
            return
        }
        
        if let firstRect = itemPositions[currentTodos.first?.id ?? UUID()], location.y < firstRect.minY {
            closestIndex = 0
        } else if let lastRect = itemPositions[currentTodos.last?.id ?? UUID()], location.y > lastRect.maxY {
            closestIndex = currentTodos.count
        }
        
        withAnimation(.easeInOut(duration: 0.15)) {
            insertionIndex = closestIndex
        }
    }
    
    private func handleDragEnded() {
        guard let dragging = draggingItem else {
            resetDragState()
            return
        }
        
        let currentTodos = todoStore.filteredTodos
        guard let currentIndex = currentTodos.firstIndex(where: { $0.id == dragging.id }),
              let targetIndex = insertionIndex else {
            resetDragState()
            return
        }
        
        if currentIndex == targetIndex || (currentIndex + 1 == targetIndex) {
            resetDragState()
            return
        }
        
        // 在完整的 todos 数组中重新排序
        guard let fullCurrentIndex = todoStore.todos.firstIndex(where: { $0.id == dragging.id }) else {
            resetDragState()
            return
        }
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            let todo = todoStore.todos.remove(at: fullCurrentIndex)
            
            // 计算在完整数组中的插入位置
            let adjustedTargetIndex = targetIndex > currentIndex ? targetIndex - 1 : targetIndex
            var fullTargetIndex = 0
            
            if adjustedTargetIndex == 0 {
                fullTargetIndex = 0
            } else if adjustedTargetIndex >= currentTodos.count {
                fullTargetIndex = todoStore.todos.count
            } else {
                let targetTodo = currentTodos[adjustedTargetIndex]
                fullTargetIndex = todoStore.todos.firstIndex(where: { $0.id == targetTodo.id }) ?? todoStore.todos.count
            }
            
            todoStore.todos.insert(todo, at: fullTargetIndex)
        }
        
        resetDragState()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isLayoutReady = true
        }
    }
    
    private func resetDragState() {
        DispatchQueue.main.async {
            self.draggingItem = nil
            self.dragPosition = .zero
            self.forceUpdate.toggle()
            
            withAnimation(.easeOut(duration: 0.2)) {
                self.insertionIndex = nil
            }
            
            self.itemPositions = [:]
            self.isLayoutReady = false
        }
    }
    
    // MARK: - 任务操作方法
    
    private func addNewTodo() {
        let title = newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        
        todoStore.addTodo(title: title)
        newTodoTitle = ""
    }
    
    private func startEditing(todo: TodoItem) {
        editingTodo = todo
        editingText = todo.title
    }
    
    private func endEditing(todo: TodoItem) {
        if let editingTodo = editingTodo, editingTodo.id == todo.id {
            let newTitle = editingText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !newTitle.isEmpty && newTitle != todo.title {
                todoStore.updateTodo(todo: todo, newTitle: newTitle)
            }
        }
        
        editingTodo = nil
        editingText = ""
    }
}

// MARK: - 任务行视图
struct TodoRowView: View {
    let todo: TodoItem
    @Binding var isEditing: Bool
    @Binding var editingText: String
    let onToggleCompletion: (TodoItem) -> Void
    let onDelete: (TodoItem) -> Void
    let onEdit: (TodoItem) -> Void
    let onEndEditing: (TodoItem) -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // 拖拽手柄
            Image(systemName: "line.3.horizontal")
                .foregroundColor(.gray.opacity(0.6))
                .font(.system(size: 16))
            
            // 完成状态图标
            Button(action: { onToggleCompletion(todo) }) {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(todo.isCompleted ? .green : .gray.opacity(0.5))
            }
            .buttonStyle(PlainButtonStyle())
            
            // 任务标题（可编辑）
            if isEditing {
                TextField("任务标题", text: $editingText)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(.system(size: 15))
                    .onSubmit {
                        onEndEditing(todo)
                    }
            } else {
                Text(todo.title)
                    .font(.system(size: 15))
                    .foregroundColor(todo.isCompleted ? .secondary : .primary)
                    .strikethrough(todo.isCompleted)
                    .onTapGesture(count: 2) {
                        onEdit(todo)
                    }
            }
            
            Spacer()
            
            // 操作按钮
            HStack(spacing: 8) {
                if isEditing {
                    Button("完成") {
                        onEndEditing(todo)
                    }
                    .font(.caption)
                    .foregroundColor(.accentColor)
                } else {
                    Button(action: { onEdit(todo) }) {
                        Image(systemName: "pencil")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: { onDelete(todo) }) {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}

#Preview {
    TodoListView()
        .environmentObject(TodoStore())
}
