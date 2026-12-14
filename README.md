# 缓存助手 · 燕宝宝专属超级 SSVIP 版

基于 hotd0g 沙盒逃逸（Simon Münch / lostfnm，github.com/lostfnm/hotd0g，GPLv3）。
美化/桌面整理思路参考 Facet（huami1314，GPLv3），代码自写，未整段复制。
界面按 Liquid Glass 规范：苹果灰 #EFEFF4、正文 #1D1D1F、主色 #3291FF、控件高 32/40/48、间隙≥8、按压弹簧 ω=16 ζ=0.6。行图标为真实 App 图标素材，打包在 Assets 里。

## 功能
1. 扫描/清理各 App 缓存（只删 Library/Caches 与 tmp，二次确认）
2. 微信资料导出（图片/视频/文件/语音到文档目录）
3. 侧载 App 数据备份/恢复
4. 文件浏览
5. 钱包卡面更换（自动备份+还原，换完强退钱包重开）
6. App 图标更换（WebClip）+ 角标自定义/清除（备份还原，注销桌面生效）
7. 状态栏自定义（运营商/网络/信号/时钟/电量/Wi-Fi/隐藏 VPN；应用后注销，还原后立即重启勿先注销）
8. 相机隐藏开关 + 系统调整（秒数/Safari 无限标签等；改完立即重启勿先注销）
9. 通话录音提示音静音（备份还原）
10. AI 整理桌面（OpenAI 兼容接口，用户填 Key；预览后写入，守恒校验，自动快照，Dock 不动；本地排序/解散文件夹/还原最初布局；NeoSpring 注销）

每个改系统文件的功能改前自动备份到文档目录 SysBackups，可一键还原。

## 编译
- GitHub Actions：推到仓库自动云编译未签名 IPA（.github/workflows/build.yml），在 Actions 页下载产物。
- Mac 本地：brew install xcodegen && xcodegen，Xcode 打开 Archive。

## 安装（全能签）
1. IPA 传到 iPhone，全能签导入，用自己的证书签名。
2. 设置→通用→VPN与设备管理 信任证书。
3. 打开先在首页点一键清理扫描。通道靠 iCloud Drive 引导，确认已开启；扫不到先打开一次「文件」App。

## 注意
- 系统文件类功能（状态栏/图标/角标/桌面布局）无法在开发机实机验证，首次用请先确认备份在，桌面布局写坏可能导致桌面异常，还原入口在桌面页。
- 通话录音提示音在有些地区是法定告知，静音前确认当地规则。
- 含 GPLv3 代码，分发须遵守 GPLv3。

<!-- build trigger 2026-12-14 -->
