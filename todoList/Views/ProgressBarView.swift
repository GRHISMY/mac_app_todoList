//
//  ProgressBarView.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import SwiftUI

struct ProgressBarView: View {
    @EnvironmentObject var todoStore: TodoStore
    @State private var animatedProgress: Double = 0.0
    
    private var progressColor: Color {
        switch animatedProgress {
        case 0.0..<0.25:
            return .red
        case 0.25..<0.5:
            return .orange
        case 0.5..<0.75:
            return Color.green.opacity(0.7) // 淡绿色
        default:
            return .green
        }
    }
    
    private var progressGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: .red, location: 0.0),
                Gradient.Stop(color: .red, location: 0.25),
                Gradient.Stop(color: .orange, location: 0.25),
                Gradient.Stop(color: .orange, location: 0.5),
                Gradient.Stop(color: Color.green.opacity(0.7), location: 0.5),
                Gradient.Stop(color: Color.green.opacity(0.7), location: 0.75),
                Gradient.Stop(color: .green, location: 0.75),
                Gradient.Stop(color: .green, location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    var body: some View {
        VStack(spacing: 16) {
            headerView
            progressBarSection
            actionButtonsSection
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .onAppear {
            updateAnimatedProgress()
        }
        .onChange(of: todoStore.completionProgress) { _ in
            updateAnimatedProgress()
        }
    }
    
    // MARK: - 标题视图
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("任务进度")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("跟踪您的任务完成情况")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(animatedProgress * 100))%")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(progressColor)
                    .animation(.easeInOut(duration: 0.6), value: animatedProgress)
                
                Text("\(todoStore.completedCount)/\(todoStore.totalCount)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - 进度条区域
    private var progressBarSection: some View {
        VStack(spacing: 12) {
            // 主进度条
            ZStack(alignment: .leading) {
                // 背景条
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 16)
                
                // 渐变背景（完整渐变）
                RoundedRectangle(cornerRadius: 8)
                    .fill(progressGradient)
                    .frame(height: 16)
                    .opacity(0.3)
                
                // 实际进度条
                RoundedRectangle(cornerRadius: 8)
                    .fill(progressColor)
                    .frame(
                        width: max(0, CGFloat(animatedProgress) * 300),
                        height: 16
                    )
                    .animation(.easeInOut(duration: 0.8), value: animatedProgress)
                
                // 进度条光泽效果
                if animatedProgress > 0 {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.white.opacity(0.3),
                                    Color.white.opacity(0.1),
                                    Color.clear
                                ]),
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(
                            width: max(0, CGFloat(animatedProgress) * 300),
                            height: 16
                        )
                        .animation(.easeInOut(duration: 0.8), value: animatedProgress)
                }
            }
            .frame(width: 300)
            
            // 进度标记
            progressMarkers
        }
    }
    
    // MARK: - 进度标记
    private var progressMarkers: some View {
        HStack {
            ForEach([0, 25, 50, 75, 100], id: \.self) { percentage in
                VStack(spacing: 4) {
                    Rectangle()
                        .fill(animatedProgress >= Double(percentage) / 100.0 ? progressColor : Color.gray.opacity(0.4))
                        .frame(width: 2, height: 8)
                        .animation(.easeInOut(duration: 0.6), value: animatedProgress)
                    
                    Text("\(percentage)%")
                        .font(.caption2)
                        .foregroundColor(animatedProgress >= Double(percentage) / 100.0 ? progressColor : .secondary)
                        .animation(.easeInOut(duration: 0.6), value: animatedProgress)
                }
                
                if percentage < 100 {
                    Spacer()
                }
            }
        }
        .frame(width: 300)
    }
    
    // MARK: - 操作按钮区域
    private var actionButtonsSection: some View {
        HStack(spacing: 12) {
            // 清除已完成任务按钮
            Button(action: {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                    todoStore.clearCompletedTodos()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "trash.circle.fill")
                        .font(.system(size: 16))
                    
                    Text("清除已完成")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red)
                )
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(todoStore.completedCount == 0)
            .opacity(todoStore.completedCount > 0 ? 1.0 : 0.6)
            
            Spacer()
            
            // 统计信息
            VStack(alignment: .trailing, spacing: 2) {
                if todoStore.totalCount > 0 {
                    Text("还剩 \(todoStore.totalCount - todoStore.completedCount) 个任务")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if animatedProgress >= 1.0 {
                        Text("🎉 所有任务完成！")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                            .scaleEffect(1.1)
                            .animation(.spring(response: 0.5, dampingFraction: 0.6), value: animatedProgress)
                    }
                } else {
                    Text("暂无任务")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    // MARK: - 辅助方法
    
    private func updateAnimatedProgress() {
        withAnimation(.easeInOut(duration: 0.8)) {
            animatedProgress = todoStore.completionProgress
        }
    }
}

// MARK: - 预览
#Preview {
    VStack {
        ProgressBarView()
            .environmentObject({
                let store = TodoStore()
                // 添加一些示例数据
                store.todos = [
                    TodoItem(title: "已完成任务1", isCompleted: true),
                    TodoItem(title: "已完成任务2", isCompleted: true),
                    TodoItem(title: "未完成任务1", isCompleted: false),
                    TodoItem(title: "未完成任务2", isCompleted: false),
                ]
                return store
            }())
    }
    .padding()
}
