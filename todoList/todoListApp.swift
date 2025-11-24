//
//  todoListApp.swift
//  todoList
//
//  Created by 慧誉 on 2025/11/18.
//

import SwiftUI
import Cocoa
import Combine

// 延迟初始化的状态栏控制器包装器
class DelayedStatusBarController: ObservableObject {
    @Published var actualController: StatusBarController = DummyStatusBarController()
    private var isInitialized = false

    func initialize(with todoStore: TodoStore) {
        guard !isInitialized else { return }

        DispatchQueue.main.async { [weak self] in
            self?.actualController = StatusBarController(todoStore: todoStore)
            self?.isInitialized = true
        }
    }
}

// 临时的空状态栏控制器，避免环境对象为 nil
class DummyStatusBarController: StatusBarController {
    init() {
        // 创建一个临时的TodoStore用于初始化
        let dummyTodoStore = TodoStore()
        super.init(todoStore: dummyTodoStore)
    }

    // 重写setupStatusBar，阻止创建实际的状态栏项
    override func setupStatusBar() {
        // 空实现，不创建状态栏项，避免重复创建
        print("🚫 DummyStatusBarController: 跳过状态栏项创建")
    }

    override func setWindowController(_ windowController: NSWindowController) {
        // 空实现，不设置窗口控制器
    }

    override func updateProgress() {
        // 空实现，不更新进度
    }
}

@main
struct todoListApp: App {
    @StateObject private var todoStore = TodoStore()
    @StateObject private var statusBarController = DelayedStatusBarController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(todoStore)
                .environmentObject(statusBarController.actualController)
                .onAppear {
                    // 在应用完全启动后创建真正的StatusBarController
                    statusBarController.initialize(with: todoStore)
                }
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
