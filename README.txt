moonsx v1.6
嗜血/英勇时播放自定义动画与音乐（适配 Midnight 12.x）

安装
1. 解压后将 moonsx 文件夹复制到：
   World of Warcraft\_retail_\Interface\AddOns\
2. 确保目录结构为：
   Interface\AddOns\moonsx\moonsx.toc
3. 游戏内重载界面：/reload
4. 打开设置：/moonsx（或 /msx），也可点小地图按钮 / 插件栏

内置素材
- 动画：Pedro、Sailor Moon、佐佐木和山田小姐、黑神话·悟空
- 音乐：pedro / sailormoon / nightdance / supermarket / wukong
- 设置中可选动画/音乐、试播，并添加自定义素材
- 配置保存到 moonsxDB（账号级 SavedVariables）

播放规则（动画两套 + 音乐统一，新增素材只复用）
- loop（Pedro / Sailor Moon）：时长=触发器设置；图集循环
- fixed（佐佐木 / 黑神话）：时长=素材 duration；图集按 fps 推进
- 音乐：一律只播一遍，不循环补齐
- 契约见 Src/MediaCatalog.lua 头部；策略解析 moonsx:ResolvePlaybackPolicy

1.6 定版
- 窗体 880×600（较 1.5.1 面积约 -22%）：削顶栏/页头/控件留白，非整体等比缩放
- 取消内容区页头栏与素材/行为页提示文案；试播/停止等宽居中
- 删除主题切换；清理死代码（TriggerBus:Register、音乐循环续播路径等）
- 播放契约固化：动画仅 loop / fixed 两套；音乐一律只播一遍（ResolvePlaybackPolicy）
- 随机：洗牌队列一轮不重复；绑定音乐 / 随机混搭两档
- 佐佐木素材换新：preview-cut 同步 40s / 以视频高为直径居中裁方 / 256 帧圆形图集 + supermarket.ogg（40s，含片尾定格）；NIGHT DANCER 保留可选手动配对
- Sailor Moon 帧率 24→20；性能批次（OnUpdate 按需、UI 懒创建、UNIT_AURA 合并）
- Interface 120100/120007；luacheck 0 警告 / 37 项全绿

1.5.1 定版
- Moonlit Studio：顶栏四页签（素材 / 行为 / 自定义 / 关于）；窗体 1000×680；左 42% 设置 / 右 58% 英雄预览
- 播放+触发合并为「行为」页；关于页使用说明去掉小地图/插件栏描述
- 月紫月光主题 + moonsx 柔银/柔紫字标；圆形舞台、试播进度与 Ready/Playing 状态
- 预览纹理强制居中；圆形旋转素材播放时放大并由 ClipsChildren 裁切
- 超市素材显示名改为「佐佐木和山田小姐」
- 浏览器预览（options.html）与游戏实现对齐；test_v151 布局断言；36 项全绿 / luacheck 0 警告

1.5.0 定版
- 设置窗口重构为 L2 骨架：左侧导航 + 中部页面 + 右侧常驻预览
  （当时五页：素材/播放/触发/自定义素材/关于；1.5.1 起播放+触发合并为「行为」）
- 内容区标题栏镜像当前页名称 + 右侧提示语（参考 RXPGuides）
- 单主题「月夜银青」：语义 token + 控件注册式重绘；旧存档中已删除主题自动回退默认
- 品牌标识：月亮圆点 + MOON/SX 双色字标（随主题 token 着色）
- 控件契约：按钮五态（idle/hover/pressed/active/disabled），
  SetEnabled/Refresh/tooltip 全覆盖；新增滑块控件（尺寸/时长/冷却）
- 下拉重写：全屏点击捕手 + ESC 逐层关闭（UISpecialFrames）
  + 当前项 » 标记 + 120ms 展开动效（战斗中跳过）
- 页面拆分 Src/UI/Pages/*；自定义素材并入设置页（独立窗口移除）
- VBox 布局器替代手算坐标
- 预览面板：试播前静态展示素材首帧（不自动播放、不出声）；
  「试播」完整播放动画与音乐，「停止」同时停止两者并复位首帧；
  帧计数 + 元数据摘要（帧数·fps·一轮时长·音乐时长）
- 素材显示/播放行为/触发三分区各自「恢复默认」
- 关于页：版本 / 使用 / 内置素材 / 版权（著作权归原作者，不主张版权）
- 设置窗口位置拖拽后持久化
- 新增回归：主题切换重绘/控件契约/下拉/布局/窗口位置/预览面板/恢复默认
  （35 项断言全绿，luacheck 0 警告）

1.4.0 定版
- 触发总线 TriggerBus：检测器信号统一过闸门（开关/冷却/去重）再触发
- Secret 降级链：精确扫描 → updateInfo 存在性信号（auraInstanceID 去重）
  → 全受限时一次性提示手动兜底；嗜血判定不再只依赖单一数据通路
- UNIT_AURA 预过滤（非新增直接跳过）+ 0.1s 事件合并，动画音乐全关时
  自动注销事件监听
- 播放核心重做 PlaybackSession：配对/时长/计时/来源一次决策，
  动画状态收编到动画框实例
- 短音乐按触发时长循环补齐（实测内置音乐时长写入 catalog，
  循环续播不重复打断游戏音乐）
- 随机改为洗牌队列：一轮内不重复，抽空后重洗；自定义素材增删即时重洗
- 播放中改尺寸/换素材实时生效；自动触发失败提示在成功后复位
- 试播按钮播放中显示「播放中…」禁用态
- CI 门禁：GitHub Actions 跑 luacheck + 离线测试；测试脚本跨平台
- 新增回归：三种 Secret 场景/洗牌不重复/音乐循环/实时生效（34 项断言全绿）

1.3.1 定版
- 音乐打断修正：播放前闪避游戏音乐（Sound_EnableMusic）；
  Music 声道改为先 StopMusic 再播，不再静音自己
- 随机模式停止时长与实际播放素材一致（消除二次抽样）
- 嗜血去重重做：会话级 + 墙钟到期持久化，/reload 后不再误触发
- 小地图按钮：拖拽不再误开设置，悬停提示，右键试播；插件栏同入口
- 关闭设置仅停止试播，不打断真实嗜血庆祝；播放占用时有提示
- 自定义素材：撞名自动追加后缀，删除改为两步确认
- 播放页新增「重置动画框位置」；触发页文案同步 1.3 时长语义
- 适配 12.1：UNIT_AURA secret payload 放行（注册已按 player 过滤），
  避免 8 月 11 日补丁后战斗中不触发
- luacheck 0 警告；新增回归测试（打断时机/随机一致/去重语义/secret payload）

1.3
- Pedro / Sailor Moon 按触发器时长播放（循环），不再几秒就停
- 加固 /moonsx 注册（初始化优先 + PLAYER_LOGIN 复核）
- 移除无效事件 ADDON_DISABLED（修复 Midnight 报错）
- 关闭设置时停止试播；关闭按钮改为 ASCII X
- 下拉箭头 SetRotation 统一走 CreateVector2D 封装
- 移除 Wonder Woman 素材
- 适配 Interface 120100（12.1）及 12.0.x

1.2
- 黑神话·悟空 Bloodlust Edition：256 帧圆形图集 + 约 40s 原声
- 修复 Midnight SetMask / SetRotation；图集 2 的幂

开发
- 打包：tools\release\pack-release.bat → dist\moonsx-1.6.zip
- 测试：dev\test.bat；静态检查：tools\check.bat
- 预览：preview\start-preview.bat → http://127.0.0.1:8899/preview/hub.html
- 仓库分区说明见 tools\README.txt
