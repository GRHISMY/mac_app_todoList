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
            .coordinateSpace(name: "dragContainer")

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
        VStack(spacing: 12) {
            // 主筛选器
            HStack(spacing: 0) {
                ForEach(TodoStore.TaskFilter.allCases, id: \.self) { filter in
                    FilterButton(
                        title: filter.rawValue,
                        icon: iconForFilter(filter),
                        isSelected: todoStore.filter == filter,
                        action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                todoStore.filter = filter
                            }
                        }
                    )
                }

                Spacer()

                // 统计信息
                HStack(spacing: 4) {
                    Text("\(todoStore.completedCount)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.green)
                    Text("/")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text("\(todoStore.totalCount)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.green.opacity(0.7))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color.green.opacity(0.1))
                )
            }

            // 仅在"已完成"筛选项显示排序切换
            if todoStore.filter == .completed {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)

                    Text("排序：")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)

                    ForEach(TodoStore.SortOption.allCases, id: \.self) { option in
                        SortButton(
                            title: option.rawValue,
                            isSelected: todoStore.sortOption == option,
                            action: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    todoStore.sortOption = option
                                }
                            }
                        )
                    }

                    Spacer()
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
        .padding(.horizontal)
        .animation(.easeInOut(duration: 0.25), value: todoStore.filter)
    }

    private func iconForFilter(_ filter: TodoStore.TaskFilter) -> String {
        switch filter {
        case .all: return "list.bullet"
        case .pending: return "circle"
        case .completed: return "checkmark.circle.fill"
        }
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
                                        value: [todo.id: geo.frame(in: .named("dragContainer"))]
                                    )
                                }
                            )
                            .simultaneousGesture(
                                DragGesture(minimumDistance: 5, coordinateSpace: .named("dragContainer"))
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
        guard let dragging = draggingItem,
              var targetIndex = insertionIndex else {
            resetDragState()
            return
        }

        // 获取当前在完整数组中的位置
        guard let fullCurrentIndex = todoStore.todos.firstIndex(where: { $0.id == dragging.id }) else {
            resetDragState()
            return
        }

        // 获取拖拽元素在过滤数组中的当前位置
        // 由于calculateInsertionIndex是基于包含拖拽元素的filteredTodos计算的，
        // 如果targetIndex > currentIndex，需要减1来得到正确的插入位置
        if let currentIndexInFiltered = todoStore.filteredTodos.firstIndex(where: { $0.id == dragging.id }),
           targetIndex > currentIndexInFiltered {
            targetIndex -= 1
        }

        // 获取当前过滤后的todos（不包括正在拖拽的项目）
        let currentFilteredTodos = todoStore.filteredTodos.filter { $0.id != dragging.id }

        // 计算在完整数组中的目标插入位置
        var fullTargetIndex: Int

        if targetIndex == 0 {
            // 插入到列表开头
            fullTargetIndex = 0
        } else if targetIndex >= currentFilteredTodos.count {
            // 插入到列表末尾
            fullTargetIndex = todoStore.todos.count
        } else {
            // 插入到指定位置之后
            let beforeTargetTodo = currentFilteredTodos[targetIndex - 1]
            if let beforeTargetIndex = todoStore.todos.firstIndex(where: { $0.id == beforeTargetTodo.id }) {
                fullTargetIndex = beforeTargetIndex + 1
            } else {
                fullTargetIndex = todoStore.todos.count - 1
            }
        }

        // 如果目标位置就是当前位置，不需要移动
        if fullCurrentIndex == fullTargetIndex ||
           (fullCurrentIndex < fullTargetIndex && fullCurrentIndex == fullTargetIndex - 1) {
            resetDragState()
            return
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            // 从完整数组中移除项目
            let todo = todoStore.todos.remove(at: fullCurrentIndex)

            // 调整目标索引：如果移除的项目在目标位置之前，目标位置需要减1
            let adjustedTargetIndex = fullCurrentIndex < fullTargetIndex ? fullTargetIndex - 1 : fullTargetIndex

            // 确保索引在有效范围内
            let finalTargetIndex = max(0, min(adjustedTargetIndex, todoStore.todos.count))

            // 插入到新位置
            todoStore.todos.insert(todo, at: finalTargetIndex)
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

// MARK: - 筛选按钮组件
struct FilterButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
            }
            .foregroundColor(isSelected ? .white : .secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? Color.accentColor : Color.gray.opacity(0.12))
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 排序按钮组件
struct SortButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .accentColor : .secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
                )
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? Color.accentColor.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
                )
        }
        .buttonStyle(PlainButtonStyle())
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
            
            // 任务标题和日期（可编辑）
            VStack(alignment: .leading, spacing: 4) {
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

                    // 仅在已完成任务且非编辑模式下显示日期
                    if todo.isCompleted && !isEditing {
                        HStack(spacing: 12) {
                            if let createdDate = todo.formattedCreatedDate() {
                                Text("创建: \(createdDate)")
                                    .font(.caption2)
                                    .foregroundColor(todo.isDeleted ? Color.gray.opacity(0.5) : .secondary)
                            }

                            if let completedDate = todo.formattedCompletedDate() {
                                Text("完成: \(completedDate)")
                                    .font(.caption2)
                                    .foregroundColor(todo.isDeleted ? Color.gray.opacity(0.5) : .secondary)
                            }

                            if todo.isDeleted, let deletedDate = todo.formattedDeletedDate() {
                                Text("删除: \(deletedDate)")
                                    .font(.caption2)
                                    .foregroundColor(.red.opacity(0.7))
                            }
                        }
                    }
                }
            }
            
            Spacer()
            
            // 操作按钮和已删除标签
            HStack(spacing: 8) {
                if todo.isDeleted {
                    // 已删除标签
                    Text("已删除")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.red.opacity(0.7))
                        )
                } else if isEditing {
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
                .fill(todo.isDeleted ? Color.gray.opacity(0.1) : Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(todo.isDeleted ? Color.gray.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
        )
        .opacity(todo.isDeleted ? 0.6 : 1.0)
    }
}

#Preview {
    TodoListView()
        .environmentObject(TodoStore())
}
