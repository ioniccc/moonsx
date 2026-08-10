moonsx 仓库分区（开发区文件不进入 addon zip）

发布区（= zip 内容，仓库根平铺）
  moonsx.toc  moonsx.tga  README.txt  Src\  Media\

开发区
  dev\        离线测试（WoWMock）；入口 dev\test.bat
  tools\      构建与工具（本目录）
  preview\    浏览器预览；入口 preview\start-preview.bat（端口 8899）

产物区
  dist\       仅存放打包产物 zip（本地目录，不入库）

发布门禁（每次小版本/大版本定版前必过）
  1. dev\test.bat 全绿；tools\check.bat（luacheck）0 警告
  2. WoW 12.0（或当前最新）接口/API 规范检验：
     toc Interface 版本号、移除/变更 API 扫描、Secret Value 守卫、
     新 API 机会核对、luacheck/mock 配置同步
     （细则见 .cursor\rules\wow-api-release-gate.mdc）
  3. tools\release\pack-release.bat 出包并校验 zip 内容

tools\ 结构
  build_preview_atlases.py        TGA → preview\*-atlas.png
  build_gif_atlas_tga.py          通用 GIF → TGA 图集
  build_supermarket_from_images.py  超市素材构建（图片版）
  build_supermarket_from_nc_ed.py   超市素材构建（NC ED 版）
  build_icon_v4.py                插件图标（源文件在 tools\icon\）
  check.bat                       luacheck 静态检查（vendored 于 luacheck\）
  release\pack-release.bat        打包 dist\moonsx-<VERSION>.zip
  release\VERSION                 当前版本号
  scrape\                         一次性抓取/诊断脚本（历史归档，不再维护）
  image_work\                     图像工作区（本地，不入库）
