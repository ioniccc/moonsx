moonsx v1.3
嗜血/英勇时播放自定义动画与音乐（适配 Midnight 12.x）

安装
1. 解压后将 moonsx 文件夹复制到：
   World of Warcraft\_retail_\Interface\AddOns\
2. 确保目录结构为：
   Interface\AddOns\moonsx\moonsx.toc
3. 游戏内重载界面：/reload
4. 打开设置：/moonsx（或 /msx）

内置素材
- 动画：Pedro、Sailor Moon、在超市后门邂逅的两人、黑神话·悟空
- 音乐：pedro / sailormoon / nightdance / wukong
- 设置中可选动画/音乐、试播，并添加自定义素材
- 配置保存到 moonsxDB（账号级 SavedVariables）

1.3 定版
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
- 打包：pack-release.bat → dist\moonsx-1.3.zip
- 预览：start-preview.bat → http://127.0.0.1:8899/preview/hub.html
