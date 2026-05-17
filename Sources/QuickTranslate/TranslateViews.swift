import SwiftUI

// MARK: - Popover View (shown when clicking menu bar)

struct TranslatePopoverView: View {
    @EnvironmentObject var service: TranslationService

    var body: some View {
        VStack(spacing: 12) {
            Text("\u{1F310} 快捷翻译")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color(red: 70/255, green: 140/255, blue: 70/255))

            TextEditor(text: $service.sourceText)
                .font(.system(size: 13))
                .frame(height: 80)
                .padding(6)
                .background(Color.white)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(red: 180/255, green: 220/255, blue: 180/255), lineWidth: 1)
                )
                .overlay(alignment: .topLeading) {
                    if service.sourceText.isEmpty {
                        Text("输入或粘贴要翻译的文字...")
                            .font(.system(size: 13))
                            .foregroundColor(Color(red: 170/255, green: 200/255, blue: 170/255))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 14)
                            .allowsHitTesting(false)
                    }
                }

            HStack(spacing: 6) {
                languagePicker(title: "源语言", selection: $service.sourceLanguage)
                Button(action: {
                    let tmp = service.sourceLanguage
                    service.sourceLanguage = service.targetLanguage
                    service.targetLanguage = tmp
                }) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 11))
                        .foregroundColor(Color(red: 100/255, green: 180/255, blue: 100/255))
                }
                .buttonStyle(.plain)
                .help("交换语言")
                languagePicker(title: "目标语言", selection: $service.targetLanguage)
            }

            Button(action: { service.translate() }) {
                HStack(spacing: 6) {
                    if service.isTranslating {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
                    Text(service.isTranslating ? "翻译中..." : "翻译")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 100/255, green: 180/255, blue: 100/255),
                            Color(red: 80/255, green: 160/255, blue: 80/255)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
            .disabled(service.sourceText.isEmpty || service.isTranslating)

            if !service.translatedText.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Divider()
                    Text(service.translatedText)
                        .font(.system(size: 13))
                        .foregroundColor(Color(red: 51/255, green: 51/255, blue: 51/255))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color(red: 240/255, green: 250/255, blue: 240/255))
                        .cornerRadius(8)
                }
            }

            if let error = service.errorMessage {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundColor(Color(red: 220/255, green: 80/255, blue: 80/255))
            }

            Spacer()
        }
        .padding(14)
        .frame(width: 360)
        .background(Color(red: 248/255, green: 252/255, blue: 248/255))
    }

    @ViewBuilder
    func languagePicker(title: String, selection: Binding<String>) -> some View {
        Picker(title, selection: selection) {
            ForEach(service.availableLanguages, id: \.0) { code, name in
                Text(name).tag(code)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white)
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color(red: 180/255, green: 220/255, blue: 180/255), lineWidth: 1)
        )
    }
}

// MARK: - Bubble View (shown near cursor after hotkey)

struct TranslateBubbleView: View {
    @EnvironmentObject var service: TranslationService

    var body: some View {
        VStack(spacing: 0) {
            // Close button bar
            HStack {
                Spacer()
                Button(action: { closeBubble() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(Color(red: 180/255, green: 180/255, blue: 180/255))
                }
                .buttonStyle(.plain)
                .padding(6)
            }

            // Source text (compact)
            HStack {
                Rectangle()
                    .fill(Color(red: 100/255, green: 180/255, blue: 100/255))
                    .frame(width: 3)
                    .cornerRadius(2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(service.sourceText)
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 80/255, green: 80/255, blue: 80/255))
                        .lineLimit(2)
                    HStack(spacing: 6) {
                        Text(service.langName(service.sourceLanguage))
                            .font(.system(size: 10))
                            .foregroundColor(Color(red: 160/255, green: 160/255, blue: 160/255))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9))
                            .foregroundColor(Color(red: 160/255, green: 160/255, blue: 160/255))
                        Text(service.langName(service.targetLanguage))
                            .font(.system(size: 10))
                            .foregroundColor(Color(red: 160/255, green: 160/255, blue: 160/255))
                    }
                }
                Spacer()
            }
            .padding(10)
            .background(Color(red: 248/255, green: 248/255, blue: 248/255))

            Divider()

            if service.isTranslating {
                HStack {
                    ProgressView()
                        .scaleEffect(0.6)
                    Text("翻译中...")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 150/255, green: 150/255, blue: 150/255))
                }
                .frame(maxWidth: .infinity)
                .padding(14)
            } else if !service.translatedText.isEmpty {
                HStack(alignment: .top) {
                    Rectangle()
                        .fill(Color(red: 100/255, green: 180/255, blue: 100/255))
                        .frame(width: 3)
                        .cornerRadius(2)

                    Text(service.translatedText)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color(red: 30/255, green: 30/255, blue: 30/255))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)

                    Spacer()

                    Button(action: {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(service.translatedText, forType: .string)
                    }) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11))
                            .foregroundColor(Color(red: 150/255, green: 150/255, blue: 150/255))
                    }
                    .buttonStyle(.plain)
                    .help("复制翻译结果")
                }
                .padding(10)
                .background(Color(red: 248/255, green: 252/255, blue: 248/255))
            } else if let error = service.errorMessage {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundColor(Color(red: 220/255, green: 80/255, blue: 80/255))
                    .padding(14)
            }

            // Bottom bar with language switchers
            HStack(spacing: 6) {
                languageButton(title: service.langName(service.sourceLanguage), action: {
                    cycleLanguage(isSource: true)
                })

                // Swap button
                Button(action: { swapLanguages() }) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 11))
                        .foregroundColor(Color(red: 100/255, green: 180/255, blue: 100/255))
                        .frame(width: 24, height: 22)
                        .background(Color(red: 235/255, green: 248/255, blue: 235/255))
                        .cornerRadius(5)
                }
                .buttonStyle(.plain)
                .help("交换语言")

                languageButton(title: service.langName(service.targetLanguage), action: {
                    cycleLanguage(isSource: false)
                })
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(red: 245/255, green: 245/255, blue: 245/255))
        }
        .frame(width: 340)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 4)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(red: 200/255, green: 200/255, blue: 200/255), lineWidth: 0.5)
        )
    }

    func languageButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(Color(red: 100/255, green: 180/255, blue: 100/255))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color(red: 235/255, green: 248/255, blue: 235/255))
                .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }

    func swapLanguages() {
        let tmp = service.sourceLanguage
        service.sourceLanguage = service.targetLanguage
        service.targetLanguage = tmp
        service.translate()
    }

    func cycleLanguage(isSource: Bool) {
        let codes = service.availableLanguages.map { $0.0 }
        if isSource {
            if let idx = codes.firstIndex(where: { $0 == service.sourceLanguage }) {
                service.sourceLanguage = codes[(idx + 1) % codes.count]
                service.translate()
            }
        } else {
            if let idx = codes.firstIndex(where: { $0 == service.targetLanguage }) {
                service.targetLanguage = codes[(idx + 1) % codes.count]
                service.translate()
            }
        }
    }

    func closeBubble() {
        if let window = NSApp.keyWindow ?? NSApp.windows.first(where: { $0.isVisible && $0.isFloatingPanel }) {
            window.close()
        }
    }
}
