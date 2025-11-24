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
    
    // MARK: - 动画相关属性
    private var currentProgress: Double = 0.0  // 当前显示的进度
    private var targetProgress: Double = 0.0   // 目标进度
    private var animationTimer: Timer?         // 动画定时器
    private var animationStartTime: Date?      // 动画开始时间
    private var animationStartProgress: Double = 0.0  // 动画开始时的进度
    private let animationDuration: TimeInterval = 0.5  // 动画持续时间

    init(todoStore: TodoStore) {
        self.todoStore = todoStore
        // 初始化进度值
        self.currentProgress = todoStore.completionProgress
        self.targetProgress = todoStore.completionProgress
        setupStatusBar()
        setupWindowObservers()
    }
    
    deinit {
        // 清理动画定时器
        animationTimer?.invalidate()
        animationTimer = nil

        statusItem = nil
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - 状态栏设置
    
    func setupStatusBar() {
        // 首先设置应用为状态栏应用（隐藏Dock图标）
        NSApp.setActivationPolicy(.accessory)

        // 创建状态栏项，使用固定长度以确保图标正确显示
        statusItem = NSStatusBar.system.statusItem(withLength: 22)

        guard let statusItem = statusItem else {
            print("❌ StatusBarController: 无法创建状态栏项")
            return
        }

        print("✅ StatusBarController: 状态栏项创建成功")
        
        // 设置初始图标 - 强制更新
        print("🔄 StatusBarController: 开始设置初始图标")
        let initialProgress = todoStore.completionProgress
        print("📊 StatusBarController: 初始进度: \(Int(initialProgress * 100))%")
        currentProgress = initialProgress
        targetProgress = initialProgress
        updateIconWithCurrentProgress()

        // 设置进度监听
        setupProgressObserver()
        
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
            print("✅ StatusBarController: 状态栏按钮配置成功")
        } else {
            print("❌ StatusBarController: 无法获取状态栏按钮")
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
        
        // 手动监听 TodoStore 的变化（使用 KVO 或 Combine）- 优化更新频率
        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.updateStatusBarIcon()
            self?.updateMenuTitle()
        }
    }
    
    private func updateStatusBarIcon() {
        guard let statusItem = statusItem else {
            print("❌ StatusBarController: 状态栏项不存在，无法更新图标")
            return
        }

        let newTargetProgress = todoStore.completionProgress

        // 如果目标进度发生变化，启动动画
        if abs(newTargetProgress - targetProgress) > 0.001 {
            print("🎬 StatusBarController: 开始进度动画，从 \(Int(currentProgress * 100))% 到 \(Int(newTargetProgress * 100))%")
            startProgressAnimation(to: newTargetProgress)
        }
    }

    private func startProgressAnimation(to newProgress: Double) {
        // 停止之前的动画
        animationTimer?.invalidate()

        // 设置动画参数
        animationStartTime = Date()
        animationStartProgress = currentProgress
        targetProgress = newProgress

        // 创建动画定时器，更高频率更新以获得更平滑的动画
        animationTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            self?.updateAnimationFrame()
        }
    }

    private func updateAnimationFrame() {
        guard let startTime = animationStartTime else {
            animationTimer?.invalidate()
            return
        }

        let elapsed = Date().timeIntervalSince(startTime)
        let progress = min(elapsed / animationDuration, 1.0)

        // 使用缓入缓出动画曲线
        let easedProgress = easeInOut(progress)

        // 计算当前应该显示的进度
        currentProgress = animationStartProgress + (targetProgress - animationStartProgress) * easedProgress

        // 更新图标
        updateIconWithCurrentProgress()

        // 动画完成时停止定时器
        if progress >= 1.0 {
            currentProgress = targetProgress
            animationTimer?.invalidate()
            animationTimer = nil
            print("✅ StatusBarController: 进度动画完成，当前进度: \(Int(currentProgress * 100))%")
        }
    }

    private func updateIconWithCurrentProgress() {
        print("🎨 StatusBarController: updateIconWithCurrentProgress 被调用，进度: \(Int(currentProgress * 100))%")

        guard let statusItem = statusItem else {
            print("❌ StatusBarController: statusItem 为空")
            return
        }

        print("🖼️ StatusBarController: 开始创建进度图标")
        let image = createProgressIcon(progress: currentProgress)
        print("🖼️ StatusBarController: 图标创建完成，尺寸: \(image.size)")

        DispatchQueue.main.async {
            if let button = statusItem.button {
                button.image = image
                print("✅ StatusBarController: 图标已设置到状态栏按钮")
            } else {
                print("❌ StatusBarController: 无法获取状态栏按钮")
            }
        }
    }

    // 缓入缓出动画函数
    private func easeInOut(_ t: Double) -> Double {
        return t * t * (3.0 - 2.0 * t)
    }
    
    private func createProgressIcon(progress: Double) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        
        // 确保图像创建成功
        guard image.isValid else {
            print("❌ StatusBarController: 无法创建有效的NSImage")
            return NSImage() // 返回空图像作为备选
        }

        // 锁定焦点进行绘制
        image.lockFocusFlipped(false)
        
        // 清除背景
        NSColor.clear.setFill()
        NSRect(origin: .zero, size: size).fill()
        
        let rect = NSRect(x: 1, y: 1, width: 16, height: 16)
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius: CGFloat = 7
        
        // 绘制背景圆环 - 优化颜色和可见性
        let backgroundPath = NSBezierPath()
        backgroundPath.appendArc(
            withCenter: center,
            radius: radius,
            startAngle: 0,
            endAngle: 360
        )
        backgroundPath.lineWidth = 2.0

        // 根据系统外观模式选择更清晰的背景色
        let backgroundColor: NSColor
        if NSApp.effectiveAppearance.name == .darkAqua {
            // 深色模式：使用较亮的白色，提高透明度
            backgroundColor = NSColor.white.withAlphaComponent(0.4)
        } else {
            // 浅色模式：使用较深的灰色，提高透明度
            backgroundColor = NSColor.darkGray.withAlphaComponent(0.8)
        }
        backgroundColor.setStroke()
        backgroundPath.stroke()

        // 绘制进度圆环或占位圆环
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
        } else {
            // 当进度为0时，绘制一个明显的占位圆环
            let placeholderPath = NSBezierPath()
            placeholderPath.appendArc(
                withCenter: center,
                radius: radius,
                startAngle: 90,
                endAngle: 85, // 只绘制一小段弧线作为占位符
                clockwise: true
            )
            placeholderPath.lineWidth = 3.0  // 增加线宽，更明显

            // 使用更明显的颜色作为占位符
            let placeholderColor: NSColor
            if NSApp.effectiveAppearance.name == .darkAqua {
                // 深色模式：使用更亮的颜色
                placeholderColor = NSColor.systemBlue.withAlphaComponent(0.7)
            } else {
                // 浅色模式：使用更深的颜色
                placeholderColor = NSColor.systemBlue.withAlphaComponent(0.8)
            }
            placeholderColor.setStroke()
            placeholderPath.stroke()
            print("🔵 StatusBarController: 绘制了蓝色占位圆环 (0%进度)")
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
