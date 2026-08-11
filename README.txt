moonsx v1.6
嗜血 / 英勇时播放自定义动画与音乐（适配 WoW Midnight 12.x）

打开设置：/moonsx 或 /msx（也可点小地图按钮 / 插件栏）


安装
----
1. 解压后将 moonsx 文件夹放到：
   World of Warcraft\_retail_\Interface\AddOns\
2. 确认存在：
   Interface\AddOns\moonsx\moonsx.toc
3. 游戏内 /reload，在插件列表中启用 moonsx


功能
----
- 检测到嗜血类光环时自动播放动画与音乐
- Moonlit Studio 设置窗：素材 / 行为 / 自定义 / 关于
- 右侧预览：静态首帧；「试播」完整播放，「停止」同时停画停声
- 随机：洗牌队列一轮不重复；可选「绑定音乐」或「动画/音乐分别混搭」
- 可调显示尺寸、播放时长、冷却、仅副本/仅战斗、声道、打断游戏音乐
- 支持添加自定义图集与音乐；配置保存在账号级 moonsxDB


内置素材
--------
动画
  · Pedro（循环）
  · Sailor Moon（循环）
  · 佐佐木和山田小姐（固定片，默认）
  · 黑神话·悟空（固定片）

音乐
  · pedro / sailormoon / supermarket / wukong
  · NIGHT DANCER（imase，可选手动配对）


播放规则
--------
动画只有两套策略（新增素材选其一复用）：

  loop（Pedro / Sailor Moon）
    时长 = 行为页「播放时长」（默认 40s）；图集按 fps 循环

  fixed（佐佐木 / 黑神话）
    时长 = 素材自带 duration；图集按 fps 推进到片尾

音乐一律只播一遍，不循环补齐。

契约见 Src/MediaCatalog.lua；策略解析 moonsx:ResolvePlaybackPolicy。


版权
----
内置动画与音乐的著作权归原作者及权利人所有。
本插件仅供个人娱乐与非商业展示，不主张版权；权利人可联系移除。


开发
----
打包：tools\release\pack-release.bat → dist\moonsx-1.6.zip
测试：dev\test.bat
静态检查：tools\check.bat
浏览器预览：preview\start-preview.bat → http://127.0.0.1:8899/preview/hub.html

仓库分区与发布门禁见 tools\README.txt。
Interface：120100 / 120007 / 120005 / 120001。
