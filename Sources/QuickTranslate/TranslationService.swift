import Foundation

@MainActor
class TranslationService: ObservableObject {
    @Published var sourceText: String = ""
    @Published var translatedText: String = ""
    @Published var isTranslating: Bool = false
    @Published var errorMessage: String?

    @Published var sourceLanguage: String = "en"
    @Published var targetLanguage: String = "zh-Hans"

    let availableLanguages: [(String, String)] = [
        ("en", "英语"),
        ("zh-Hans", "简体中文"),
        ("zh-Hant", "繁体中文"),
        ("ja", "日语"),
        ("ko", "韩语"),
        ("fr", "法语"),
        ("de", "德语"),
        ("es", "西班牙语"),
        ("pt", "葡萄牙语"),
        ("it", "意大利语"),
        ("ru", "俄语"),
    ]

    func langName(_ code: String) -> String {
        availableLanguages.first { $0.0 == code }?.1 ?? code
    }

    func translate() {
        guard !sourceText.isEmpty else { return }
        isTranslating = true
        errorMessage = nil
        translatedText = ""

        let text = sourceText
        let sl = mapLangToGoogle(sourceLanguage)
        let tl = mapLangToGoogle(targetLanguage)

        Task.detached { [weak self] in
            let result = await self?.pythonTranslate(text: text, sl: sl, tl: tl)
            await MainActor.run {
                self?.isTranslating = false
                if let result = result {
                    self?.translatedText = result
                } else {
                    self?.errorMessage = "翻译失败，请检查网络连接"
                }
            }
        }
    }

    private func mapLangToGoogle(_ code: String) -> String {
        switch code {
        case "zh-Hans": return "zh-cn"
        case "zh-Hant": return "zh-tw"
        default: return code
        }
    }

    private func pythonTranslate(text: String, sl: String, tl: String) async -> String? {
        // Escape text for Python
        var escaped = text
        escaped = escaped.replacingOccurrences(of: "\\", with: "\\\\")
        escaped = escaped.replacingOccurrences(of: "'", with: "\\'")
        escaped = escaped.replacingOccurrences(of: "\n", with: "\\n")

        let pythonScript = """
import sys
sys.path.insert(0, '/Users/lcc/Library/Python/3.9/lib/python/site-packages')
from googletrans import Translator
t = Translator()
result = t.translate('\(escaped)', src='\(sl)', dest='\(tl)')
print('OK:' + result.text)
"""

        let task = Process()
        task.launchPath = "/usr/bin/python3"
        task.arguments = ["-c", pythonScript]

        let pipe = Pipe()
        let errPipe = Pipe()
        task.standardOutput = pipe
        task.standardError = errPipe

        return await withCheckedContinuation { continuation in
            task.terminationHandler = { _ in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8),
                   output.hasPrefix("OK:") {
                    let result = String(output.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !result.isEmpty {
                        continuation.resume(returning: result)
                    } else {
                        continuation.resume(returning: nil)
                    }
                } else {
                    let err = String(data: errData, encoding: .utf8) ?? "unknown error"
                    print("[Translate] Python error: \(err)")
                    continuation.resume(returning: nil)
                }
            }
            do {
                try task.run()
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }
}
