//
//  DraggableTodoListDemo.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import SwiftUI

struct DraggableTodoListDemo: View {
    @EnvironmentObject var todoStore: TodoStore

    // 拖拽状态管理
    @State private var draggingItem: TodoItem?
    @State private var dragPosition: CGPoint = .zero
    @State private var insertionIndex: Int?
    @State private var itemPositions: [UUID: CGRect] = [:]
    @State private var isLayoutReady = false
    @State private var forceUpdate = false
    
    private let rowHeight: CGFloat = 60
    
    @State private var newTodoTitle = ""

    var body: some View {
        VStack {
            // 添加新待办事项的输入框
            HStack {
                TextField("添加新的待办事项", text: $newTodoTitle, onCommit: {
                    addNewTodo()
                })
                .textFieldStyle(RoundedBorderTextFieldStyle())

                Button("添加") {
                    addNewTodo()
                }
                .disabled(newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)
            .padding(.top)

            // 主列表容器
            ZStack {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(Array(todoStore.todos.enumerated()), id: \.element.id) { index, todo in
                            // 只显示未被拖拽的项目
                            if draggingItem?.id != todo.id {
                                VStack(spacing: 0) {
                                    // 在指定位置显示占位符
                                    if insertionIndex == index {
                                        placeholderView
                                    }

                                    TodoRowView(
                                        todo: todo,
                                        isEditing: .constant(false),
                                        editingText: .constant(""),
                                        onToggleCompletion: { todoStore.toggleCompletion(for: $0) },
                                        onDelete: { todoStore.deleteTodo(todo: $0) },
                                        onEdit: { _ in },
                                        onEndEditing: { _ in }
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
                        if insertionIndex == todoStore.todos.count {
                            placeholderView
                        }
                    }
                    .padding()
                    .onPreferenceChange(PositionPreferenceKey.self) { positions in
                        self.itemPositions = positions
                        // 标记布局已准备就绪
                        if !positions.isEmpty && !self.isLayoutReady {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                self.isLayoutReady = true
                            }
                        }
                    }
                }

                // 浮动拖拽元素 - 使用 ZStack 覆盖在最上层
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
        }
        .frame(minWidth: 500, minHeight: 600)
        .onAppear {
            // 视图出现时延迟启用拖拽，确保布局已完成
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                if !self.isLayoutReady {
                    self.isLayoutReady = true
                }
            }
        }
    }
    
    // 占位符视图
    var placeholderView: some View {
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
    
    // 处理拖拽变化
    func handleDragChanged(todo: TodoItem, value: DragGesture.Value) {
        // 确保布局已准备好
        guard isLayoutReady else { return }
        
        // 设置拖拽状态并强制更新视图
        DispatchQueue.main.async {
            self.draggingItem = todo
            self.dragPosition = value.location
            self.forceUpdate.toggle()
            
            // 计算插入位置
            self.calculateInsertionIndex(at: value.location)
        }
    }
    
    // 计算插入位置
    func calculateInsertionIndex(at location: CGPoint) {
        // 如果位置信息未准备好，使用当前拖拽项的索引作为默认值
        guard !itemPositions.isEmpty else {
            if let dragging = draggingItem,
               let currentIndex = todoStore.todos.firstIndex(where: { $0.id == dragging.id }) {
                insertionIndex = currentIndex
            } else {
                insertionIndex = 0
            }
            return
        }

        var closestIndex = 0
        var minDistance = CGFloat.infinity
        var foundValidPosition = false

        // 找到距离拖拽位置最近的项
        for (index, todo) in todoStore.todos.enumerated() {
            guard let rect = itemPositions[todo.id] else { continue }

            foundValidPosition = true
            let itemMidY = rect.midY
            let distance = abs(location.y - itemMidY)

            if distance < minDistance {
                minDistance = distance

                // 如果在项的上半部分，插入到该项之前；否则插入到之后
                if location.y < itemMidY {
                    closestIndex = index
                } else {
                    closestIndex = index + 1
                }
            }
        }

        // 如果没有找到任何有效位置，使用默认值
        guard foundValidPosition else {
            if let dragging = draggingItem,
               let currentIndex = todoStore.todos.firstIndex(where: { $0.id == dragging.id }) {
                insertionIndex = currentIndex
            } else {
                insertionIndex = 0
            }
            return
        }
        
        // 处理边界情况
        if let firstRect = itemPositions[todoStore.todos.first?.id ?? UUID()], location.y < firstRect.minY {
            // 拖到第一项上方
            closestIndex = 0
        } else if let lastRect = itemPositions[todoStore.todos.last?.id ?? UUID()], location.y > lastRect.maxY {
            // 拖到最后一项下方
            closestIndex = todoStore.todos.count
        }
        
        withAnimation(.easeInOut(duration: 0.15)) {
            insertionIndex = closestIndex
        }
    }
    
    // 处理拖拽结束
    func handleDragEnded() {
        guard let dragging = draggingItem,
              let currentIndex = todoStore.todos.firstIndex(where: { $0.id == dragging.id }),
              let targetIndex = insertionIndex else {
            resetDragState()
            return
        }

        // 如果位置没变，直接重置
        if currentIndex == targetIndex || (currentIndex + 1 == targetIndex) {
            resetDragState()
            return
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            // 移除原位置
            todoStore.todos.remove(at: currentIndex)

            // 插入到新位置（需要调整索引）
            let adjustedIndex = targetIndex > currentIndex ? targetIndex - 1 : targetIndex
            todoStore.todos.insert(dragging, at: adjustedIndex)
        }
        
        // 重置状态并清空位置信息，强制重新收集
        resetDragState()
        
        // 延迟后允许下一次拖拽
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isLayoutReady = true
        }
    }
    
    // 重置拖拽状态
    func resetDragState() {
        DispatchQueue.main.async {
            // 立即重置拖拽项，防止被下一次拖拽误用
            self.draggingItem = nil
            self.dragPosition = .zero
            self.forceUpdate.toggle()
            
            // 动画重置插入位置指示器
            withAnimation(.easeOut(duration: 0.2)) {
                self.insertionIndex = nil
            }
            
            // 清空位置信息并标记布局未就绪，强制重新收集位置
            self.itemPositions = [:]
            self.isLayoutReady = false
        }
    }

    // 添加新的待办事项
    func addNewTodo() {
        let trimmedTitle = newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            todoStore.addTodo(title: trimmedTitle)
            newTodoTitle = ""
        }
    }
}



// Preference Key for tracking item positions
struct PositionPreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]
    
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

struct DraggableTodoListDemo_Previews: PreviewProvider {
    static var previews: some View {
        DraggableTodoListDemo()
            .environmentObject(TodoStore())
    }
}
