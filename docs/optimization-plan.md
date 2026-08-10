# moonsx 审阅与优化方案汇总（2026-08-07）

> 来源：1.5.1 发包后的全项目审阅（性能 + 界面 + WoW 12.1 接口规范对照）。
> 状态：**三批次已全部落地**（2026-08-07，37 项测试全绿 / luacheck 0 警告）；U9/U10 评估后不做，见文末。

## 本轮已完成

| 事项 | 结果 |
|---|---|
| 预览动画窗口偏移修复 | canvas 位图 380×380 但只绘制左上 300×300 导致视觉偏左上；已对齐位图/显示/绘制尺寸（`preview/options.html`），Lua 侧纹理强制 CENTER + 开播/停播重 Fit（`Src/UI/PreviewPane.lua`） |
| 关于页删除小地图/插件栏描述 | `Src/UI/Pages/AboutPage.lua` + `options.html` 已同步（入口功能未改） |
| 1.5.1 出包 | `dist/moonsx-1.5.1.zip`（34 项，toc 全齐，77,150,269 字节） |

### 1.5.1 发包门禁结果

- Interface `120100,120007,120005,120001`：通过（零售 12.0.7 / PTR 12.1）
- 危险 API（SetMask / SetTexture(nil) / atan2 / 无效事件）：无命中
- Secret Value 守卫（`TriggerBus.CanReadNumber`）：在位
- `dev\test.bat`：36 passed；luacheck：0 警告
- README 1.5.1 定版说明已更正为 Moonlit Studio 布局

## 审阅总评

- **性能 7.5/10**：播放路径干净（OnUpdate 按需注册/注销）、UNIT_AURA 有 0.1s 合并 + addedAuras 预过滤、无热路径 CreateFrame 泄漏。问题集中在预览面板与旋转路径。
- **界面 7.2/10**：骨架与控件契约强、主题 token 一致；短板在行为页溢出、试播态一致性、四页密度失衡。

## 性能优化清单

### 高

| # | 问题 | 位置 | 方案 |
|---|---|---|---|
| P1 | 旋转素材每帧 `CreateVector2D`（40s@60fps ≈ 2400 次分配） | `Src/AtlasMath.lua:9-10` | 模块级缓存 center 向量复用 |
| P2 | 预览 OnUpdate 永久挂载，设置窗打开即每帧空转 | `Src/UI/PreviewPane.lua:252` | 12.1 用 `Frame:SetOnUpdateMode("Disabled"/"RunWhenVisible")`；旧端回退 `SetScript(nil)` 开关 |
| P3 | 试播时预览与主动画双路推进图集/旋转（2× SetTexCoord/SetRotation） | `PreviewPane.lua:252-280` vs `Src/Animation.lua:82-94` | 会话期间预览只刷进度条/状态，帧推进交主动画 |

### 中

| # | 问题 | 位置 | 方案 |
|---|---|---|---|
| P4 | 播放期间每帧分配 `state={...}` 与 `{applySpin=true}` | `PreviewPane.lua:256-258`、`Animation.lua:84` | 复用常驻 state 表 + 常量 opts |
| P5 | 非 spin 素材也每帧 `SetRotation(0)` | `PreviewPane.lua:262-263` | 仅 spin 时调用 |
| P6 | UNIT_AURA 每次评估 7× pcall + API | `Src/LustTrigger.lua:80-89` | 优先扫 addedAuras，精确查询兜底；pcall 降外层一次 |
| P7 | 设置 UI 加载期全量创建（~120 个主题注册） | `Src/Addon.lua:39-40` | 首次打开时懒建（OpenOptions 已有兜底） |

### 低

- P8 预览进度条 `FmtTime/SetText` 每帧 → 0.1s 节流（`PreviewPane.lua:277-278`）
- P9 `OnShow` 对含隐藏页的全部四页 Refresh → 只刷当前页（`Src/UI/OptionsPanel.lua:184-190`）

## 界面优化清单

### 高

| # | 问题 | 位置 | 方案 |
|---|---|---|---|
| U1 | 行为页 ~590px > 可用 556px，「随机混搭」展开时底部 tip 被裁切，左栏无滚动 | `Src/UI/Pages/BehaviorPage.lua`、`Src/UI/Layout.lua` | 左栏包 ScrollFrame（对齐 HTML overflow-y），或压缩行距 |
| U2 | 试播中切素材/重开窗：Refresh 复位到帧 1，出现 Playing + 帧 1 错位 | `PreviewPane.lua:219-249` vs `289-308` | session 存在时 Refresh 保持当前帧 |
| U3 | 显示尺寸滑块不刷新预览（HTML 版会刷） | `Src/UI/Pages/MediaPage.lua:58-61` | set 里补 `ctx.preview.Refresh()` |

### 中

- U4 开关标签未限宽，长文本顶到开关（`Src/UI/Widgets.lua:405-409`）→ SetWidth + 截断
- U5 四页密度失衡：素材/关于偏空、行为偏挤 → 素材页加绑定音乐摘要；自定义页音乐模式收缩表单高度
- U6 状态芯片英文 Ready/Playing → 就绪/播放中（`PreviewPane.lua:175-181`）
- U7 HTML 仿真漂移：主题名仍写「月夜银青」、自定义空列表无空态文案（`preview/options.html`）

### 低

- U8 注释漂移：`PreviewPane.lua:2` 写「约 65%」实际 58%；TopTab 步进 70 与宽 72 有 2px 叠边
- U9 主题注册表只增不减（单主题下无实际成本）→ 多主题前再瘦身
- U10 键盘可达性：页签左右方向键、主按钮 Enter

## WoW 12.1 接口规范对照

### 已合规

- UNIT_AURA 全 secret payload（12.1）：已适配（secret unit 放行 + 三路径降级，`LustTrigger.lua:126-148`）
- 按 index/instanceID 的 aura API secret 时 Lua error：未使用；只按 spellID 查（12.1 明确仍可用）
- `issecretvalue`/`canaccessvalue` 守卫在位；`math.atan(y,x)`、`SetRotation` vector2、MaskTexture 均已封装
- `getglobal`/`setglobal` deprecated、`UIParentLoadAddOn` 改名：未使用，无命中
- toc Interface 含 120100；`AddonCompartmentFunc`（12.0）已接

### 新机会

| 项 | 结论 |
|---|---|
| `Frame:SetOnUpdateMode`（12.1 新增：Disabled/RunWhenVisible/RunWhenVisibleOnce/RunOnce/RunAlways） | **并入 P2**，比手动挂卸脚本更规范，带存在性降级 |
| 径向遮罩 `TextureBase:SetRadialProgressBarPercent` 等（12.1 原生） | **新增 U11**：圆形舞台径向进度环，替代/叠加横向时间轴；也是美化方案一的核心元素 |
| VectorGraphics / SVG（12.1） | **不接**：明确不支持 rotation/masking/tex-coords，与本插件图集切帧冲突 |
| AuraContainer / `AddAuraGroup` / `AddAuraSlot`（12.1） | **不接**：面向光环展示类插件，无场景 |
| `[Bootstrap]` toc 指令（12.1） | 暂不需要；未来媒体目录按需加载可评估 |

### 风险跟进

- C1：12.1 把治疗 buff/HoT 移出 never-secret 列表；嗜血疲劳类（57723/57724/80354/95809/160455/264689/390435）目前未见变动，但路径 1 依赖其 spellID 可查 → **12.1 上线后实测**（路径 2/3 已兜底）
- C3：零售仍 120007，PTR 120100；12.1 正式上线时确认是否追加 build 号

## 落地批次路线图

1. **批次 1（性能）**：P1 + P2′（SetOnUpdateMode）+ P3 + P4 + P5 —— ✅ 已完成（2026-08-07）
   - P3 落地形式：试播（origin=user）时预览正常播放；真实嗜血（origin=auto）时预览只跟进度条，不再与主动画双路推进
   - 回归：mock 补 `SetOnUpdateMode` 桩；test_v151 新增 T6（初始 Disabled → 试播 RunWhenVisible → 停止 Disabled）；36 passed / luacheck 0 警告
2. **批次 2（界面正确性）**：U1 + U2 + U3 + U6 —— ✅ 已完成（2026-08-07）
   - U1 落地形式：行为页紧凑化（gap 5→4、滑块声明 50→44、tip 44→30 等），游标终值 -552（余量 8px），未引入 ScrollFrame
   - U2：同素材会话中 Refresh 只重排尺寸与元数据，保持当前帧；换素材仍复位帧 1
   - U6：芯片 Ready/Playing → 就绪/播放中，Lua 与 HTML 同步
   - 回归：test_v151 新增 T7（同素材 Refresh 保持帧 / 换素材复位）、T8（行为页游标 > -556）；36 passed / luacheck 0 警告
3. **批次 3（规范红利 + 打磨）**：✅ 已完成（2026-08-07）
   - U11 落地为**径向进度扫描**：舞台叠加低透明 accent 扇形层，12.1 用 `SetRadialProgressBarPercent(p)` 随会话推进；旧端隐藏，横条时间轴兜底（`PreviewPane.lua`）
   - P6：UNIT_AURA 路径 1 的 7× pcall 合并为外层单次（`LustTrigger.lua`）
   - P7：设置窗懒创建——加载期不再 eager `InitOptions`，首次打开由 `OpenOptions` 兜底；`_NotifyPlaybackState`/`RefreshMediaUI` 本有 nil 守卫（`Addon.lua`）
   - P8：预览时间文字秒级节流（`lastShownSec`），进度条/扫描仍每帧顺滑
   - P9：`OnShow` 只刷当前页 + 预览，隐藏页切页时才 Refresh（`OptionsPanel.lua`）
   - U4：开关标签限宽 `W-48` + 不换行截断（`Widgets.lua`）
   - U5：素材页加操作提示行（`MediaPage.lua`）
   - U7：Lua 自定义列表加空态文案；`options.html` 主题名改「月紫月光」
   - U8：PreviewPane 注释 65%→58%；TopTab 步进 70→72 消除叠边
   - 回归：test_core 加懒创建断言（未建窗时 Trigger 不报错）；37 passed / luacheck 0 警告

## 不做项（评估后）

- **U9 主题注册瘦身**：单主题运行时几乎不触发全量重绘，无实际成本；多主题化时再议
- **U10 键盘可达性**：`EnableKeyboard` 抢输入有焦点冲突风险，收益低；需要手柄/无障碍支持时再专项设计

每批次完成后过发布门禁：`dev\test.bat` 全绿 + luacheck 0 警告 + `.cursor/rules/wow-api-release-gate.mdc`。
