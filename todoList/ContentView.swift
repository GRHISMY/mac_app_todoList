//
//  ContentView.swift
//  todoList
//
//  Created by 慧誉 on 2025/11/18.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var todoStore: TodoStore
    @EnvironmentObject var statusBarController: StatusBarController

    var body: some View {
        VStack(spacing: 0) {
            
            Divider()

            // 主要内容区域
            TodoListView()
            
            // 进度条区域
            ProgressBarView()
                .padding()
        }
        .background(Color(NSColor.windowBackgroundColor))
        .frame(minWidth: 500, minHeight: 600)
        .onAppear {
            // 应用启动时的初始化
            statusBarController.updateProgress()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(TodoStore())
        .environmentObject(StatusBarController(todoStore: TodoStore()))
}
