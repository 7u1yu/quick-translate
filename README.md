# 快捷翻译 (Quick Translate)

macOS 菜单栏翻译工具，选中文字 → 快捷键 → 气泡翻译，基于 SwiftUI + AppKit 原生开发。

## 功能

- **快捷键翻译**：选中文字 + Option+T，翻译气泡浮现在鼠标旁
- **菜单栏翻译**：点击绿色 T 图标手动输入翻译
- **12 种语言互译**：英/中/日/韩/法/德/西/葡/意/俄/阿拉伯
- **交换语言**：点击 ↔ 一键交换源语言和目标语言
- **关闭方式**：点 ✕、按 Escape、或点击气泡外部

## 技术栈

macOS 原生：SwiftUI + AppKit + Swift Package Manager + Python googletrans

## 依赖

```bash
pip3 install googletrans==4.0.0rc1
```

## 启动

```bash
cd 快捷翻译
swift build
.build/debug/QuickTranslate &
```

首次启动需在系统设置 > 隐私与安全性 > 辅助功能中授予权限。
