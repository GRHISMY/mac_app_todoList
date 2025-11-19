//
//  DraggableTodoListDemo.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import SwiftUI

struct DraggableTodoListDemo: View {
    @State private var todos = [
        TodoItem(title: "学习SwiftUI拖拽功能"),
        TodoItem(title: "实现任务管理系统"),
        TodoItem(title: "优化用户界面设计"),
        TodoItem(title: "添加数据持久化功能"),
        TodoItem(title: "测试应用性能"),
        TodoItem(title: "编写文档说明"),
        TodoItem(title: "发布应用到App Store"),
        TodoItem(title: "收集用户反馈")
    ]
    
    // 拖拽状态管理
    @State private var draggingItem: TodoItem?
    @State private var dragPosition: CGPoint = .zero
    @State private var insertionIndex: Int?
    @State private var itemPositions: [UUID: CGRect] = [:]
    @State private var isLayoutReady = false
    @State private var forceUpdate = false
    
    private let rowHeight: CGFloat = 60
    
    var body: some View {
        ZStack {
            // 主列表容器
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(todos.enumerated()), id: \.element.id) { index, todo in
                        // 只显示未被拖拽的项目
                        if draggingItem?.id != todo.id {
                            VStack(spacing: 0) {
                                // 在指定位置显示占位符
                                if insertionIndex == index {
                                    placeholderView
                                }
                                
                                TodoRowView(todo: todo)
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
                    if insertionIndex == todos.count {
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
                TodoRowView(todo: dragging)
                    .frame(width: 450, height: rowHeight)
                    .opacity(0.95)
                    .shadow(color: .black.opacity(0.2), radius: 15, x: 0, y: 8)
                    .scaleEffect(1.05)
                    .position(dragPosition)
                    .zIndex(1000)
                    .allowsHitTesting(false)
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
    
    // 处理拖拽变化
    private func handleDragChanged(todo: TodoItem, value: DragGesture.Value) {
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
    private func calculateInsertionIndex(at location: CGPoint) {
        // 如果位置信息未准备好，使用当前拖拽项的索引作为默认值
        guard !itemPositions.isEmpty else {
            if let dragging = draggingItem,
               let currentIndex = todos.firstIndex(where: { $0.id == dragging.id }) {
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
        for (index, todo) in todos.enumerated() {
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
               let currentIndex = todos.firstIndex(where: { $0.id == dragging.id }) {
                insertionIndex = currentIndex
            } else {
                insertionIndex = 0
            }
            return
        }
        
        // 处理边界情况
        if let firstRect = itemPositions[todos.first?.id ?? UUID()], location.y < firstRect.minY {
            // 拖到第一项上方
            closestIndex = 0
        } else if let lastRect = itemPositions[todos.last?.id ?? UUID()], location.y > lastRect.maxY {
            // 拖到最后一项下方
            closestIndex = todos.count
        }
        
        withAnimation(.easeInOut(duration: 0.15)) {
            insertionIndex = closestIndex
        }
    }
    
    // 处理拖拽结束
    private func handleDragEnded() {
        guard let dragging = draggingItem,
              let currentIndex = todos.firstIndex(where: { $0.id == dragging.id }),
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
            todos.remove(at: currentIndex)
            
            // 插入到新位置（需要调整索引）
            let adjustedIndex = targetIndex > currentIndex ? targetIndex - 1 : targetIndex
            todos.insert(dragging, at: adjustedIndex)
        }
        
        // 重置状态并清空位置信息，强制重新收集
        resetDragState()
        
        // 延迟后允许下一次拖拽
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isLayoutReady = true
        }
    }
    
    // 重置拖拽状态
    private func resetDragState() {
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
}

// 任务行视图
struct TodoRowView: View {
    let todo: TodoItem
    
    var body: some View {
        HStack(spacing: 12) {
            // 拖拽手柄
            Image(systemName: "line.3.horizontal")
                .foregroundColor(.gray.opacity(0.6))
                .font(.system(size: 16))
            
            // 完成状态图标
            Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 22))
                .foregroundColor(todo.isCompleted ? .green : .gray.opacity(0.5))
            
            // 任务标题
            Text(todo.title)
                .font(.system(size: 15))
                .foregroundColor(.primary)
            
            Spacer()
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

// Preference Key for tracking item positions
struct PositionPreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]
    
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

#Preview {
    DraggableTodoListDemo()
}
