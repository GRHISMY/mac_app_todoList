### TodoList 任务日期记录与排序功能 ###
为 TodoList 应用添加任务创建日期和完成日期记录功能，并在"已完成"筛选项中实现按日期排序

## 功能需求

为 TodoList 应用新增以下功能：
1. 记录每个任务的创建日期和完成日期
2. 在已完成任务列表中显示日期信息（格式：2025-11-21 11:03）
3. 在"已完成"筛选项中提供排序切换按钮（按创建日期/按完成日期）
4. 默认按完成日期降序排序
5. "全部"和"未完成"筛选项保持手动拖拽顺序不变
6. 编辑模式下只能修改标题，日期字段不可编辑

---

## 实施步骤

### 步骤 1：扩展 TodoItem 数据模型

**文件**：`todoList/Models/TodoItem.swift`

**修改内容**：
- 添加 `createdAt: Date?` 可选字段（记录创建时间）
- 添加 `completedAt: Date?` 可选字段（记录完成时间）
- 修改 `init` 方法，支持自动设置 `createdAt`
- 添加日期格式化方法（格式：yyyy-MM-dd HH:mm）

**注意事项**：
- 字段必须是可选的，因为现有数据没有日期信息
- 需要保持 `Codable` 协议兼容性

---

### 步骤 2：扩展 TodoStore 管理逻辑

**文件**：`todoList/ViewModels/TodoStore.swift`

**修改内容**：

#### 2.1 添加排序相关状态
- 添加 `@Published var sortOption: SortOption` 属性
- 定义排序选项枚举：
  ```
  enum SortOption {
      case createdDate    // 按创建日期
      case completedDate  // 按完成日期（默认）
  }
  ```

#### 2.2 修改 addTodo 方法
- 创建新任务时自动设置 `createdAt = Date()`

#### 2.3 修改 toggleCompletion 方法
- 标记为已完成时：设置 `completedAt = Date()`
- 取消完成时：清除 `completedAt = nil`

#### 2.4 修改 filteredTodos 计算属性
- 对于"已完成"筛选项：
  - 根据 `sortOption` 进行排序
  - 按创建日期：`sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }`
  - 按完成日期：`sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }`
- 对于"全部"和"未完成"筛选项：保持原有顺序（手动拖拽顺序）

#### 2.5 数据持久化
- 确保 `sortOption` 也被持久化到 UserDefaults
- 使用单独的 key 存储排序选项

---

### 步骤 3：更新 TodoListView 界面

**文件**：`todoList/Views/TodoListView.swift`

**修改内容**：

#### 3.1 在 filterView 中添加排序切换按钮
- 仅在 `filter == .completed` 时显示
- 使用 Picker 或 SegmentedControl 切换排序方式
- 选项：["创建日期", "完成日期"]
- 布局建议：放在筛选器右侧或下方

#### 3.2 更新 TodoRowView
- 在任务标题下方或右侧显示日期信息
- 仅在已完成任务中显示
- 显示格式：
  - 创建日期：`创建: 2025-11-21 11:03`
  - 完成日期：`完成: 2025-11-21 11:03`
- 使用较小的字体和次要颜色
- 编辑模式下不显示日期

#### 3.3 禁用排序后的拖拽
- 当 `filter == .completed` 时，禁用拖拽手势
- 或者提示用户：排序模式下无法手动调整顺序

---

### 步骤 4：创建日期格式化工具

**文件**：`todoList/Utilities/DateFormatter+Extension.swift`（新建）

**内容**：
- 创建静态 DateFormatter 实例
- 格式：`yyyy-MM-dd HH:mm`
- 提供便捷方法：`Date.formattedString()` 和 `String.parseDate()`

---

### 步骤 5：更新数据持久化

**文件**：`todoList/ViewModels/TodoStore.swift`

**修改内容**：
- 确保 JSONEncoder/Decoder 正确处理 Date 类型
- 设置日期编码策略：`encoder.dateEncodingStrategy = .iso8601`
- 设置日期解码策略：`decoder.dateDecodingStrategy = .iso8601`

---

### 步骤 6：处理现有数据兼容性

**文件**：`todoList/ViewModels/TodoStore.swift`

**修改内容**：
- 在 `loadTodos()` 中添加容错处理
- 如果解码失败（因为旧数据没有日期字段），使用自定义解码逻辑
- 或者提供迁移方案：为现有任务设置默认日期（可选）

**注意**：用户表示会删除测试数据，所以无需特别处理现有数据

---

## 技术要点

### 日期处理
- 使用 Swift 的 `Date` 类型
- 使用 `DateFormatter` 进行格式化
- 注意时区问题（使用本地时区）

### 排序逻辑
- 使用 `sorted(by:)` 方法
- 对于 nil 值，使用 `.distantPast` 作为默认值
- 降序排序：较新的日期在前

### UI 布局
- 日期信息不应占用过多空间
- 使用较小的字体（.caption 或 .caption2）
- 颜色使用 .secondary 保持视觉层次

### 数据迁移
- 新字段使用可选类型（`Date?`）
- 保持向后兼容性
- 不影响现有功能

---

## 测试要点

1. **创建任务**：验证 createdAt 自动记录
2. **完成任务**：验证 completedAt 自动记录
3. **取消完成**：验证 completedAt 被清除
4. **日期显示**：验证格式正确（2025-11-21 11:03）
5. **排序功能**：
   - 切换排序方式，验证列表重新排序
   - 验证降序排序（最新在前）
6. **筛选项**：
   - "全部"和"未完成"：保持拖拽顺序
   - "已完成"：应用排序
7. **编辑功能**：验证编辑时日期不可修改
8. **数据持久化**：重启应用后日期信息保留
9. **拖拽功能**：验证在"已完成"排序模式下的行为

---

## 文件清单

需要修改的文件：
1. `todoList/Models/TodoItem.swift` - 添加日期字段
2. `todoList/ViewModels/TodoStore.swift` - 添加排序逻辑
3. `todoList/Views/TodoListView.swift` - 添加排序切换 UI
4. `todoList/Views/TodoListView.swift` 中的 `TodoRowView` - 显示日期

需要新建的文件：
1. `todoList/Utilities/DateFormatter+Extension.swift` - 日期格式化工具（可选）

---

## 注意事项

1. **不影响现有功能**：
   - 拖拽排序在"全部"和"未完成"中仍然可用
   - 数据持久化不受影响

2. **用户体验**：
   - 排序切换应该流畅，带动画
   - 日期显示不应过于突出，避免视觉干扰

3. **性能考虑**：
   - 排序操作在计算属性中进行，不影响原始数据
   - 使用懒加载避免不必要的排序

4. **边界情况**：
   - 处理 nil 日期值
   - 处理日期相同的情况（保持稳定排序）

updateAtTime: 2025/11/21 11:11:39

planId: c78b3487-ef76-480a-881d-1c426356b24f