//
//  todoListApp.swift
//  todoList
//
//  Created by 慧誉 on 2025/11/18.
//

import SwiftUI

@main
struct todoListApp: App {
    private let todoStore = TodoStore()
    private let statusBarController: StatusBarController

    init() {
        // 创建 StatusBarController 实例
        statusBarController = StatusBarController(todoStore: todoStore)

        // 设置应用为状态栏应用（隐藏Dock图标）
        NSApp.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(todoStore)
                .environmentObject(statusBarController)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 520, height: 700)
        .commands {
            // 移除默认的关闭窗口命令
            CommandGroup(replacing: .newItem) {
                Button("隐藏窗口") {
                    NSApp.setActivationPolicy(.accessory)
                }
                .keyboardShortcut("w", modifiers: [.command])
            }
        }
    }
}
