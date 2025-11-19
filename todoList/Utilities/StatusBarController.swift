//
//  StatusBarController.swift
//  todoList
//
//  Created by Aone Copilot on 2025/11/19.
//

import Cocoa
import SwiftUI
import Combine

class StatusBarController: ObservableObject {
    private var statusItem: NSStatusItem?
    private var todoStore: TodoStore
    private var windowController: NSWindowController?
    
    @Published var isMainWindowVisible = false
    
    init(todoStore: TodoStore) {
        self.todoStore = todoStore
        setupStatusBar()
        setupWindowObservers()
    }
    
    deinit {
        statusItem = nil
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - 状态栏设置
    
    private func setupStatusBar() {
        // 创建状态栏项
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        guard let statusItem = statusItem else { return }
        
        // 设置初始图标
        updateStatusBarIcon()
        
        // 创建菜单
        let menu = NSMenu()
        
        // 显示/隐藏主窗口
        let toggleWindowItem = NSMenuItem(
            title: "显示主窗口",
            action: #selector(toggleMainWindow),
            keyEquivalent: ""
        )
        toggleWindowItem.target = self
        menu.addItem(toggleWindowItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // 快速统计信息
        let statsItem = NSMenuItem(
            title: "任务统计",
            action: nil,
            keyEquivalent: ""
        )
        menu.addItem(statsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // 退出应用
        let quitItem = NSMenuItem(
            title: "退出 TodoList",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)
        
        statusItem.menu = menu
        
        // 设置点击行为
        if let button = statusItem.button {
            button.action = #selector(statusBarButtonClicked(_:))
            button.target = self
        }
        
        // 监听任务变化以更新图标
        setupProgressObserver()
    }
    
    // MARK: - 窗口管理
    
    private func setupWindowObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidBecomeKey),
            name: NSWindow.didBecomeKeyNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidResignKey),
            name: NSWindow.didResignKeyNotification,
            object: nil
        )
    }
    
    @objc private func windowDidBecomeKey(_ notification: Notification) {
        isMainWindowVisible = true
        updateMenuTitle()
    }
    
    @objc private func windowDidResignKey(_ notification: Notification) {
        // 延迟检查，因为窗口可能只是暂时失去焦点
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if NSApp.keyWindow == nil {
                self.isMainWindowVisible = false
                self.updateMenuTitle()
            }
        }
    }
    
    // MARK: - 状态栏交互
    
    @objc private func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        // 左键点击切换窗口显示
        if NSApp.currentEvent?.type == .leftMouseUp {
            toggleMainWindow()
        }
    }
    
    @objc private func toggleMainWindow() {
        if isMainWindowVisible || NSApp.keyWindow != nil {
            // 隐藏窗口
            NSApp.hide(nil)
            isMainWindowVisible = false
        } else {
            // 显示窗口
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            
            // 显示主窗口
            if let window = NSApp.windows.first {
                window.makeKeyAndOrderFront(nil)
                window.center()
            }
            isMainWindowVisible = true
        }
        updateMenuTitle()
    }
    
    private func updateMenuTitle() {
        guard let menu = statusItem?.menu,
              let toggleItem = menu.items.first else { return }
        
        toggleItem.title = isMainWindowVisible ? "隐藏主窗口" : "显示主窗口"
        
        // 更新统计信息
        if menu.items.count > 2 {
            let statsItem = menu.items[2]
            statsItem.title = "完成进度: \(todoStore.completedCount)/\(todoStore.totalCount) (\(Int(todoStore.completionProgress * 100))%)"
        }
    }
    
    // MARK: - 进度图标更新
    
    private func setupProgressObserver() {
        // 监听任务数据变化
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("TodoStoreDidChange"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateStatusBarIcon()
            self?.updateMenuTitle()
        }
        
        // 手动监听 TodoStore 的变化（使用 KVO 或 Combine）
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateStatusBarIcon()
            self?.updateMenuTitle()
        }
    }
    
    private func updateStatusBarIcon() {
        guard let statusItem = statusItem else { return }
        
        let progress = todoStore.completionProgress
        let image = createProgressIcon(progress: progress)
        
        DispatchQueue.main.async {
            statusItem.button?.image = image
        }
    }
    
    private func createProgressIcon(progress: Double) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        
        image.lockFocus()
        
        // 清除背景
        NSColor.clear.setFill()
        NSRect(origin: .zero, size: size).fill()
        
        let rect = NSRect(x: 1, y: 1, width: 16, height: 16)
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius: CGFloat = 7
        
        // 绘制背景圆环
        let backgroundPath = NSBezierPath()
        backgroundPath.appendArc(
            withCenter: center,
            radius: radius,
            startAngle: 0,
            endAngle: 360
        )
        backgroundPath.lineWidth = 2.0
        NSColor.gray.withAlphaComponent(0.3).setStroke()
        backgroundPath.stroke()
        
        // 绘制进度圆环
        if progress > 0 {
            let progressPath = NSBezierPath()
            let startAngle: CGFloat = 90 // 从顶部开始
            let endAngle = startAngle - (360 * progress) // 顺时针方向
            
            progressPath.appendArc(
                withCenter: center,
                radius: radius,
                startAngle: startAngle,
                endAngle: endAngle,
                clockwise: true
            )
            progressPath.lineWidth = 2.0
            
            // 根据进度设置颜色
            let progressColor: NSColor
            switch progress {
            case 0.0..<0.25:
                progressColor = NSColor.systemRed
            case 0.25..<0.5:
                progressColor = NSColor.systemOrange
            case 0.5..<0.75:
                progressColor = NSColor.systemGreen.withAlphaComponent(0.7)
            default:
                progressColor = NSColor.systemGreen
            }
            
            progressColor.setStroke()
            progressPath.stroke()
        }
        
        // 如果进度为100%，在中心添加完成标记
        if progress >= 1.0 {
            let checkmarkRect = NSRect(x: center.x - 3, y: center.y - 2, width: 6, height: 4)
            let checkmarkPath = NSBezierPath()
            checkmarkPath.move(to: NSPoint(x: checkmarkRect.minX, y: checkmarkRect.midY))
            checkmarkPath.line(to: NSPoint(x: checkmarkRect.midX, y: checkmarkRect.minY))
            checkmarkPath.line(to: NSPoint(x: checkmarkRect.maxX, y: checkmarkRect.maxY))
            checkmarkPath.lineWidth = 1.5
            NSColor.systemGreen.setStroke()
            checkmarkPath.stroke()
        }
        
        image.unlockFocus()
        
        // 设置为模板图像以适配系统主题
        image.isTemplate = false
        return image
    }
    
    // MARK: - 公共接口
    
    func setWindowController(_ windowController: NSWindowController) {
        self.windowController = windowController
    }
    
    func updateProgress() {
        updateStatusBarIcon()
        updateMenuTitle()
    }
}

// MARK: - TodoStore 扩展通知
extension TodoStore {
    func notifyStatusBarUpdate() {
        NotificationCenter.default.post(name: NSNotification.Name("TodoStoreDidChange"), object: nil)
    }
}
