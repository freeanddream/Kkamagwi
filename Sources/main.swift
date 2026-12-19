import Cocoa
import Carbon
import Vision
import AVFoundation

// MARK: - Language Definitions

struct LangOption {
    let code: String
    let label: String
    let englishName: String
    let deeplCode: String
    let speechLocale: String
}

let sourceLanguages: [LangOption] = [
    LangOption(code: "auto", label: "자동", englishName: "Auto", deeplCode: "", speechLocale: "en-US"),
    LangOption(code: "ko", label: "한국어", englishName: "Korean", deeplCode: "KO", speechLocale: "ko-KR"),
    LangOption(code: "en", label: "영어", englishName: "English", deeplCode: "EN", speechLocale: "en-US"),
    LangOption(code: "ja", label: "일본어", englishName: "Japanese", deeplCode: "JA", speechLocale: "ja-JP"),
    LangOption(code: "zh-CN", label: "중국어(간)", englishName: "Simplified Chinese", deeplCode: "ZH", speechLocale: "zh-CN"),
    LangOption(code: "zh-TW", label: "중국어(번)", englishName: "Traditional Chinese", deeplCode: "ZH", speechLocale: "zh-TW"),
    LangOption(code: "de", label: "독일어", englishName: "German", deeplCode: "DE", speechLocale: "de-DE"),
    LangOption(code: "fr", label: "프랑스어", englishName: "French", deeplCode: "FR", speechLocale: "fr-FR"),
    LangOption(code: "es", label: "스페인어", englishName: "Spanish", deeplCode: "ES", speechLocale: "es-ES"),
    LangOption(code: "ru", label: "러시아어", englishName: "Russian", deeplCode: "RU", speechLocale: "ru-RU"),
]

let targetLanguages: [LangOption] = [
    LangOption(code: "smart", label: "한 ⇄ 영", englishName: "Auto", deeplCode: "", speechLocale: "ko-KR"),
    LangOption(code: "ko", label: "한국어", englishName: "Korean", deeplCode: "KO", speechLocale: "ko-KR"),
    LangOption(code: "en", label: "영어", englishName: "English", deeplCode: "EN-US", speechLocale: "en-US"),
    LangOption(code: "ja", label: "일본어", englishName: "Japanese", deeplCode: "JA", speechLocale: "ja-JP"),
    LangOption(code: "zh-CN", label: "중국어(간)", englishName: "Simplified Chinese", deeplCode: "ZH-HANS", speechLocale: "zh-CN"),
    LangOption(code: "zh-TW", label: "중국어(번)", englishName: "Traditional Chinese", deeplCode: "ZH-HANT", speechLocale: "zh-TW"),
    LangOption(code: "de", label: "독일어", englishName: "German", deeplCode: "DE", speechLocale: "de-DE"),
    LangOption(code: "fr", label: "프랑스어", englishName: "French", deeplCode: "FR", speechLocale: "fr-FR"),
    LangOption(code: "es", label: "스페인어", englishName: "Spanish", deeplCode: "ES", speechLocale: "es-ES"),
    LangOption(code: "ru", label: "러시아어", englishName: "Russian", deeplCode: "RU", speechLocale: "ru-RU"),
]

func languageName(for code: String) -> String {
    let normalized = code.lowercased()
    for lang in sourceLanguages where lang.code.lowercased() == normalized {
        return lang.label
    }
    if normalized.hasPrefix("en") { return "영어" }
    if normalized.hasPrefix("zh") { return "중국어" }
    return code.uppercased()
}

func englishLanguageName(for code: String) -> String {
    let normalized = code.lowercased()
    for lang in targetLanguages where lang.code.lowercased() == normalized {
        return lang.englishName
    }
    return code
}

func deeplTargetCode(for code: String) -> String {
    let normalized = code.lowercased()
    for lang in targetLanguages where lang.code.lowercased() == normalized {
        return lang.deeplCode
    }
    return code.uppercased()
}

func deeplSourceCode(for code: String) -> String? {
    let normalized = code.lowercased()
    if normalized == "auto" { return nil }
    for lang in sourceLanguages where lang.code.lowercased() == normalized {
        return lang.deeplCode.isEmpty ? nil : lang.deeplCode
    }
    return nil
}

func speechLocale(for code: String) -> String {
    let normalized = code.lowercased()
    for lang in sourceLanguages where lang.code.lowercased() == normalized {
        return lang.speechLocale
    }
    if normalized.hasPrefix("ko") { return "ko-KR" }
    if normalized.hasPrefix("ja") { return "ja-JP" }
    if normalized.hasPrefix("zh") { return "zh-CN" }
    return "en-US"
}

func containsMostlyKorean(_ text: String) -> Bool {
    var hangul = 0
    var latin = 0
    for scalar in text.unicodeScalars {
        let v = scalar.value
        if (0xAC00...0xD7A3).contains(v) || (0x3131...0x318E).contains(v) {
            hangul += 1
        } else if (0x0041...0x005A).contains(v) || (0x0061...0x007A).contains(v) {
            latin += 1
        }
    }
    return hangul > 0 && hangul >= latin
}

func formURLEncode(_ value: String) -> String {
    var allowed = CharacterSet.alphanumerics
    allowed.insert(charactersIn: "-._~")
    return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
}

// MARK: - Persistent Settings

enum TranslationEngine: String, CaseIterable {
    case free = "free"
    case deepl = "deepl"
    case gemini = "gemini"
    case openai = "openai"

    var displayName: String {
        switch self {
        case .free: return "무료 기본 (Google 자동 폴백)"
        case .deepl: return "DeepL API"
        case .gemini: return "Google Gemini API"
        case .openai: return "OpenAI API (호환 포함)"
        }
    }

    var shortName: String {
        switch self {
        case .free: return "무료"
        case .deepl: return "DeepL"
        case .gemini: return "Gemini"
        case .openai: return "OpenAI"
        }
    }
}

final class AppSettings {
    static let shared = AppSettings()
    private let defaults = UserDefaults.standard

    var engine: TranslationEngine {
        get { TranslationEngine(rawValue: defaults.string(forKey: "engine") ?? "free") ?? .free }
        set { defaults.set(newValue.rawValue, forKey: "engine") }
    }

    var deeplApiKey: String {
        get { defaults.string(forKey: "deeplApiKey") ?? "" }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "deeplApiKey") }
    }

    var geminiApiKey: String {
        get { defaults.string(forKey: "geminiApiKey") ?? "" }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "geminiApiKey") }
    }

    var geminiModel: String {
        get {
            let v = defaults.string(forKey: "geminiModel") ?? ""
            return v.isEmpty ? "gemini-2.5-flash" : v
        }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "geminiModel") }
    }

    var openaiApiKey: String {
        get { defaults.string(forKey: "openaiApiKey") ?? "" }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "openaiApiKey") }
    }

    var openaiModel: String {
        get {
            let v = defaults.string(forKey: "openaiModel") ?? ""
            return v.isEmpty ? "gpt-4o-mini" : v
        }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "openaiModel") }
    }

    var openaiBaseURL: String {
        get {
            let v = defaults.string(forKey: "openaiBaseURL") ?? ""
            return v.isEmpty ? "https://api.openai.com/v1/chat/completions" : v
        }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "openaiBaseURL") }
    }

    var fallbackToFreeOnError: Bool {
        get {
            if defaults.object(forKey: "fallbackToFreeOnError") == nil { return true }
            return defaults.bool(forKey: "fallbackToFreeOnError")
        }
        set { defaults.set(newValue, forKey: "fallbackToFreeOnError") }
    }
}

// MARK: - Translation Service (Free + DeepL + Gemini + OpenAI)

struct TranslationResult {
    let translatedText: String
    let detectedSourceLang: String
    let effectiveTargetLang: String
    let dictionaryLines: [String]
    let engineLabel: String
}

final class TranslatorService {
    private var cache: [String: TranslationResult] = [:]

    func clearCache() {
        cache.removeAll()
    }

    func translate(text: String, sourceLang: String, targetLang: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            completion(.success(TranslationResult(translatedText: "", detectedSourceLang: sourceLang, effectiveTargetLang: targetLang, dictionaryLines: [], engineLabel: "")))
            return
        }

        let resolvedTarget: String
        if targetLang == "smart" {
            resolvedTarget = containsMostlyKorean(trimmed) ? "en" : "ko"
        } else {
            resolvedTarget = targetLang
        }

        let settings = AppSettings.shared
        let selectedEngine = settings.engine
        let cacheKey = "\(selectedEngine.rawValue)|\(sourceLang)|\(resolvedTarget)|\(trimmed)"
        if let cached = cache[cacheKey] {
            completion(.success(cached))
            return
        }

        let finish: (Result<TranslationResult, Error>) -> Void = { [weak self] result in
            if case .success(let value) = result {
                self?.cache[cacheKey] = value
            }
            DispatchQueue.main.async { completion(result) }
        }

        let runFreeFallback: () -> Void = { [weak self] in
            self?.translateViaFreeChain(text: trimmed, sourceLang: sourceLang, targetLang: resolvedTarget, completion: finish)
        }

        switch selectedEngine {
        case .free:
            runFreeFallback()

        case .deepl:
            let key = settings.deeplApiKey
            if key.isEmpty {
                if settings.fallbackToFreeOnError {
                    runFreeFallback()
                } else {
                    finish(.failure(NSError(domain: "Kkamagwi", code: -100, userInfo: [NSLocalizedDescriptionKey: "DeepL API 키를 설정(⚙️)에서 입력하세요"])))
                }
                return
            }
            translateViaDeepL(text: trimmed, sourceLang: sourceLang, targetLang: resolvedTarget, apiKey: key) { res in
                switch res {
                case .success: finish(res)
                case .failure:
                    if settings.fallbackToFreeOnError { runFreeFallback() } else { finish(res) }
                }
            }

        case .gemini:
            let key = settings.geminiApiKey
            if key.isEmpty {
                if settings.fallbackToFreeOnError {
                    runFreeFallback()
                } else {
                    finish(.failure(NSError(domain: "Kkamagwi", code: -101, userInfo: [NSLocalizedDescriptionKey: "Gemini API 키를 설정(⚙️)에서 입력하세요"])))
                }
                return
            }
            translateViaGemini(text: trimmed, sourceLang: sourceLang, targetLang: resolvedTarget, apiKey: key, model: settings.geminiModel) { res in
                switch res {
                case .success: finish(res)
                case .failure:
                    if settings.fallbackToFreeOnError { runFreeFallback() } else { finish(res) }
                }
            }

        case .openai:
            let key = settings.openaiApiKey
            if key.isEmpty {
                if settings.fallbackToFreeOnError {
                    runFreeFallback()
                } else {
                    finish(.failure(NSError(domain: "Kkamagwi", code: -102, userInfo: [NSLocalizedDescriptionKey: "OpenAI API 키를 설정(⚙️)에서 입력하세요"])))
                }
                return
            }
            translateViaOpenAI(text: trimmed, sourceLang: sourceLang, targetLang: resolvedTarget, apiKey: key, model: settings.openaiModel, baseURL: settings.openaiBaseURL) { res in
                switch res {
                case .success: finish(res)
                case .failure:
                    if settings.fallbackToFreeOnError { runFreeFallback() } else { finish(res) }
                }
            }
        }
    }

    // MARK: - Paid / BYOK API Engines

    private func translateViaDeepL(text: String, sourceLang: String, targetLang: String, apiKey: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        let endpoint = apiKey.hasSuffix(":fx")
            ? "https://api-free.deepl.com/v2/translate"
            : "https://api.deepl.com/v2/translate"
        guard let url = URL(string: endpoint) else {
            completion(.failure(NSError(domain: "Kkamagwi", code: -30, userInfo: [NSLocalizedDescriptionKey: "DeepL URL 오류"])))
            return
        }

        var payload: [String: Any] = [
            "text": [text],
            "target_lang": deeplTargetCode(for: targetLang),
        ]
        if let src = deeplSourceCode(for: sourceLang) {
            payload["source_lang"] = src
        }

        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("DeepL-Auth-Key \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            guard code == 200, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let translations = json["translations"] as? [[String: Any]],
                  let first = translations.first,
                  let translated = first["text"] as? String,
                  !translated.isEmpty else {
                let msg = (code == 403) ? "DeepL API 키 인증 실패 (403)" : "DeepL 오류 (HTTP \(code))"
                completion(.failure(NSError(domain: "Kkamagwi", code: code, userInfo: [NSLocalizedDescriptionKey: msg])))
                return
            }
            let detected = (first["detected_source_language"] as? String)?.lowercased() ?? sourceLang
            completion(.success(TranslationResult(
                translatedText: translated,
                detectedSourceLang: detected,
                effectiveTargetLang: targetLang,
                dictionaryLines: [],
                engineLabel: "DeepL"
            )))
        }.resume()
    }

    private func translateViaGemini(text: String, sourceLang: String, targetLang: String, apiKey: String, model: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        let safeModel = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "gemini-2.5-flash"
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(safeModel):generateContent") else {
            completion(.failure(NSError(domain: "Kkamagwi", code: -40, userInfo: [NSLocalizedDescriptionKey: "Gemini URL 오류"])))
            return
        }

        let targetName = englishLanguageName(for: targetLang)
        let prompt = "Translate the following text naturally and accurately into \(targetName). Output ONLY the translated text with no explanations, quotes, or extra commentary:\n\n\(text)"

        let payload: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ],
            "generationConfig": [
                "temperature": 0.1
            ]
        ]

        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            guard code == 200, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let candidates = json["candidates"] as? [[String: Any]],
                  let content = candidates.first?["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let translated = parts.first?["text"] as? String else {
                let msg = (code == 400 || code == 403) ? "Gemini API 키/모델 오류 (\(code))" : "Gemini 오류 (HTTP \(code))"
                completion(.failure(NSError(domain: "Kkamagwi", code: code, userInfo: [NSLocalizedDescriptionKey: msg])))
                return
            }
            let cleaned = translated.trimmingCharacters(in: .whitespacesAndNewlines)
            let detected = (sourceLang == "auto") ? (containsMostlyKorean(text) ? "ko" : "en") : sourceLang
            completion(.success(TranslationResult(
                translatedText: cleaned,
                detectedSourceLang: detected,
                effectiveTargetLang: targetLang,
                dictionaryLines: [],
                engineLabel: "Gemini"
            )))
        }.resume()
    }

    private func translateViaOpenAI(text: String, sourceLang: String, targetLang: String, apiKey: String, model: String, baseURL: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        guard let url = URL(string: baseURL) else {
            completion(.failure(NSError(domain: "Kkamagwi", code: -50, userInfo: [NSLocalizedDescriptionKey: "OpenAI URL 오류"])))
            return
        }

        let targetName = englishLanguageName(for: targetLang)
        let payload: [String: Any] = [
            "model": model,
            "temperature": 0.1,
            "messages": [
                ["role": "system", "content": "You are a professional translator. Translate the user's text naturally and accurately into \(targetName). Output ONLY the translation without any explanation or quotes."],
                ["role": "user", "content": text]
            ]
        ]

        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            guard code == 200, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let message = choices.first?["message"] as? [String: Any],
                  let translated = message["content"] as? String else {
                let msg = (code == 401) ? "OpenAI API 키 인증 실패 (401)" : "OpenAI 오류 (HTTP \(code))"
                completion(.failure(NSError(domain: "Kkamagwi", code: code, userInfo: [NSLocalizedDescriptionKey: msg])))
                return
            }
            let cleaned = translated.trimmingCharacters(in: .whitespacesAndNewlines)
            let detected = (sourceLang == "auto") ? (containsMostlyKorean(text) ? "ko" : "en") : sourceLang
            completion(.success(TranslationResult(
                translatedText: cleaned,
                detectedSourceLang: detected,
                effectiveTargetLang: targetLang,
                dictionaryLines: [],
                engineLabel: "OpenAI"
            )))
        }.resume()
    }

    // MARK: - Free Default Chain (Google GTX -> Clients5 -> MyMemory)

    private func translateViaFreeChain(text: String, sourceLang: String, targetLang: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        translateViaGoogleGTX(text: text, sourceLang: sourceLang, targetLang: targetLang) { [weak self] res1 in
            guard let self = self else { return }
            switch res1 {
            case .success:
                completion(res1)
            case .failure:
                self.translateViaClients5(text: text, sourceLang: sourceLang, targetLang: targetLang) { res2 in
                    switch res2 {
                    case .success:
                        completion(res2)
                    case .failure:
                        self.translateViaMyMemory(text: text, sourceLang: sourceLang, targetLang: targetLang, completion: completion)
                    }
                }
            }
        }
    }

    private func translateViaGoogleGTX(text: String, sourceLang: String, targetLang: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        var components = URLComponents(string: "https://translate.googleapis.com/translate_a/single")!
        components.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: sourceLang),
            URLQueryItem(name: "tl", value: targetLang),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "dt", value: "bd"),
        ]
        guard let url = components.url else {
            completion(.failure(NSError(domain: "Kkamagwi", code: -1, userInfo: [NSLocalizedDescriptionKey: "요청 생성 실패"])))
            return
        }

        var request = URLRequest(url: url, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)", forHTTPHeaderField: "User-Agent")
        request.httpBody = "q=\(formURLEncode(text))".data(using: .utf8)

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200, let data = data else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                completion(.failure(NSError(domain: "Kkamagwi", code: code, userInfo: [NSLocalizedDescriptionKey: "번역 서버 응답 오류 (HTTP \(code))"])))
                return
            }
            guard let root = try? JSONSerialization.jsonObject(with: data) as? [Any] else {
                completion(.failure(NSError(domain: "Kkamagwi", code: -3, userInfo: [NSLocalizedDescriptionKey: "번역 응답 해석 실패"])))
                return
            }

            var translatedParts: [String] = []
            if let sentences = root.first as? [Any] {
                for item in sentences {
                    if let pair = item as? [Any], let chunk = pair.first as? String {
                        translatedParts.append(chunk)
                    }
                }
            }
            let joined = translatedParts.joined()
            guard !joined.isEmpty else {
                completion(.failure(NSError(domain: "Kkamagwi", code: -4, userInfo: [NSLocalizedDescriptionKey: "번역 결과가 비어 있습니다."])))
                return
            }

            var dictLines: [String] = []
            if root.count > 1, let dictSections = root[1] as? [Any] {
                for section in dictSections {
                    if let arr = section as? [Any],
                       let pos = arr.first as? String,
                       arr.count > 1,
                       let terms = arr[1] as? [String],
                       !terms.isEmpty {
                        dictLines.append("[\(pos)] \(terms.prefix(5).joined(separator: ", "))")
                    }
                }
            }

            let detected = (root.count > 2 ? (root[2] as? String) : nil) ?? sourceLang
            completion(.success(TranslationResult(
                translatedText: joined,
                detectedSourceLang: detected,
                effectiveTargetLang: targetLang,
                dictionaryLines: dictLines,
                engineLabel: "무료"
            )))
        }.resume()
    }

    private func translateViaClients5(text: String, sourceLang: String, targetLang: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        var components = URLComponents(string: "https://clients5.google.com/translate_a/t")!
        components.queryItems = [
            URLQueryItem(name: "client", value: "dict-chrome-ex"),
            URLQueryItem(name: "sl", value: sourceLang),
            URLQueryItem(name: "tl", value: targetLang),
        ]
        guard let url = components.url else {
            completion(.failure(NSError(domain: "Kkamagwi", code: -10, userInfo: [NSLocalizedDescriptionKey: "보조 서버 요청 실패"])))
            return
        }

        var request = URLRequest(url: url, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)", forHTTPHeaderField: "User-Agent")
        request.httpBody = "q=\(formURLEncode(text))".data(using: .utf8)

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200, let data = data else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                completion(.failure(NSError(domain: "Kkamagwi", code: code, userInfo: [NSLocalizedDescriptionKey: "보조 서버 응답 오류 (HTTP \(code))"])))
                return
            }
            guard let root = try? JSONSerialization.jsonObject(with: data) as? [Any] else {
                completion(.failure(NSError(domain: "Kkamagwi", code: -11, userInfo: [NSLocalizedDescriptionKey: "보조 서버 응답 해석 실패"])))
                return
            }

            if let nested = root.first as? [Any], let translated = nested.first as? String, !translated.isEmpty {
                let detected = (nested.count > 1 ? (nested[1] as? String) : nil) ?? sourceLang
                completion(.success(TranslationResult(
                    translatedText: translated,
                    detectedSourceLang: detected,
                    effectiveTargetLang: targetLang,
                    dictionaryLines: [],
                    engineLabel: "무료"
                )))
                return
            }
            if let strings = root as? [String] {
                let joined = strings.joined()
                if !joined.isEmpty {
                    completion(.success(TranslationResult(
                        translatedText: joined,
                        detectedSourceLang: sourceLang,
                        effectiveTargetLang: targetLang,
                        dictionaryLines: [],
                        engineLabel: "무료"
                    )))
                    return
                }
            }
            completion(.failure(NSError(domain: "Kkamagwi", code: -12, userInfo: [NSLocalizedDescriptionKey: "번역 결과를 읽지 못했습니다."])))
        }.resume()
    }

    private func translateViaMyMemory(text: String, sourceLang: String, targetLang: String, completion: @escaping (Result<TranslationResult, Error>) -> Void) {
        let src = (sourceLang == "auto") ? (containsMostlyKorean(text) ? "ko" : "en") : sourceLang
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
        components.queryItems = [
            URLQueryItem(name: "q", value: String(text.prefix(500))),
            URLQueryItem(name: "langpair", value: "\(src)|\(targetLang)"),
        ]
        guard let url = components.url else {
            completion(.failure(NSError(domain: "Kkamagwi", code: -20, userInfo: [NSLocalizedDescriptionKey: "번역 서버 연결 실패"])))
            return
        }

        URLSession.shared.dataTask(with: URLRequest(url: url, timeoutInterval: 10)) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let respData = json["responseData"] as? [String: Any],
                  let translated = respData["translatedText"] as? String,
                  !translated.isEmpty else {
                completion(.failure(NSError(domain: "Kkamagwi", code: -21, userInfo: [NSLocalizedDescriptionKey: "잠시 후 다시 시도해 주세요 (요청 제한)"])))
                return
            }
            completion(.success(TranslationResult(
                translatedText: translated,
                detectedSourceLang: src,
                effectiveTargetLang: targetLang,
                dictionaryLines: [],
                engineLabel: "MyMemory"
            )))
        }.resume()
    }
}

// MARK: - Settings Window Controller

final class SettingsWindowController: NSObject {
    private var window: NSPanel?
    private var enginePopup: NSPopUpButton!
    private var deeplField: NSSecureTextField!
    private var geminiKeyField: NSSecureTextField!
    private var geminiModelField: NSTextField!
    private var openaiKeyField: NSSecureTextField!
    private var openaiModelField: NSTextField!
    private var openaiUrlField: NSTextField!
    private var fallbackCheckbox: NSButton!
    private var savedHintLabel: NSTextField!
    var onSave: (() -> Void)?

    func show() {
        if window == nil {
            buildWindow()
        }
        loadValues()
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func buildWindow() {
        let rect = NSRect(x: 0, y: 0, width: 440, height: 390)
        let w = NSPanel(
            contentRect: rect,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        w.title = "Kkamagwi 설정 (API)"
        w.level = .floating
        w.isReleasedWhenClosed = false
        window = w

        let content = NSView(frame: rect)
        w.contentView = content

        func makeLabel(_ text: String, bold: Bool = false) -> NSTextField {
            let lbl = NSTextField(labelWithString: text)
            lbl.font = bold ? NSFont.boldSystemFont(ofSize: 12) : NSFont.systemFont(ofSize: 11)
            lbl.translatesAutoresizingMaskIntoConstraints = false
            return lbl
        }

        let engineLbl = makeLabel("기본 번역 엔진", bold: true)
        enginePopup = NSPopUpButton()
        enginePopup.translatesAutoresizingMaskIntoConstraints = false
        for eng in TranslationEngine.allCases {
            enginePopup.addItem(withTitle: eng.displayName)
        }

        let deeplLbl = makeLabel("DeepL API Key (Free 키 끝 :fx 자동 인식)", bold: true)
        deeplField = NSSecureTextField()
        deeplField.placeholderString = "예: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx:fx"
        deeplField.translatesAutoresizingMaskIntoConstraints = false

        let geminiLbl = makeLabel("Google Gemini API Key & 모델", bold: true)
        geminiKeyField = NSSecureTextField()
        geminiKeyField.placeholderString = "AIza..."
        geminiKeyField.translatesAutoresizingMaskIntoConstraints = false

        geminiModelField = NSTextField()
        geminiModelField.placeholderString = "gemini-2.5-flash"
        geminiModelField.translatesAutoresizingMaskIntoConstraints = false

        let geminiRow = NSStackView(views: [geminiKeyField, geminiModelField])
        geminiRow.orientation = .horizontal
        geminiRow.spacing = 6
        geminiRow.translatesAutoresizingMaskIntoConstraints = false
        geminiModelField.widthAnchor.constraint(equalToConstant: 145).isActive = true

        let openaiLbl = makeLabel("OpenAI API Key & 모델 / 호환 엔드포인트", bold: true)
        openaiKeyField = NSSecureTextField()
        openaiKeyField.placeholderString = "sk-..."
        openaiKeyField.translatesAutoresizingMaskIntoConstraints = false

        openaiModelField = NSTextField()
        openaiModelField.placeholderString = "gpt-4o-mini"
        openaiModelField.translatesAutoresizingMaskIntoConstraints = false

        let openaiRow = NSStackView(views: [openaiKeyField, openaiModelField])
        openaiRow.orientation = .horizontal
        openaiRow.spacing = 6
        openaiRow.translatesAutoresizingMaskIntoConstraints = false
        openaiModelField.widthAnchor.constraint(equalToConstant: 145).isActive = true

        openaiUrlField = NSTextField()
        openaiUrlField.placeholderString = "https://api.openai.com/v1/chat/completions"
        openaiUrlField.font = NSFont.systemFont(ofSize: 11)
        openaiUrlField.translatesAutoresizingMaskIntoConstraints = false

        fallbackCheckbox = NSButton(checkboxWithTitle: "API 키 미입력 또는 오류 시 무료 기본 엔진으로 자동 대체", target: nil, action: nil)
        fallbackCheckbox.font = NSFont.systemFont(ofSize: 11)
        fallbackCheckbox.translatesAutoresizingMaskIntoConstraints = false

        savedHintLabel = NSTextField(labelWithString: "API 키는 이 Mac 내부에만 저장됩니다.")
        savedHintLabel.font = NSFont.systemFont(ofSize: 10)
        savedHintLabel.textColor = .secondaryLabelColor
        savedHintLabel.translatesAutoresizingMaskIntoConstraints = false

        let closeBtn = NSButton(title: "닫기", target: self, action: #selector(closeClicked))
        closeBtn.bezelStyle = .rounded

        let saveBtn = NSButton(title: "저장", target: self, action: #selector(saveClicked))
        saveBtn.bezelStyle = .rounded
        saveBtn.keyEquivalent = "\r"

        let btnRow = NSStackView(views: [savedHintLabel, NSView(), closeBtn, saveBtn])
        btnRow.orientation = .horizontal
        btnRow.spacing = 8
        btnRow.alignment = .centerY
        btnRow.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView(views: [
            engineLbl, enginePopup,
            deeplLbl, deeplField,
            geminiLbl, geminiRow,
            openaiLbl, openaiRow, openaiUrlField,
            fallbackCheckbox,
            btnRow,
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 7
        stack.translatesAutoresizingMaskIntoConstraints = false

        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -14),

            enginePopup.widthAnchor.constraint(equalTo: stack.widthAnchor),
            deeplField.widthAnchor.constraint(equalTo: stack.widthAnchor),
            geminiRow.widthAnchor.constraint(equalTo: stack.widthAnchor),
            openaiRow.widthAnchor.constraint(equalTo: stack.widthAnchor),
            openaiUrlField.widthAnchor.constraint(equalTo: stack.widthAnchor),
            btnRow.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
    }

    private func loadValues() {
        let s = AppSettings.shared
        if let idx = TranslationEngine.allCases.firstIndex(of: s.engine) {
            enginePopup.selectItem(at: idx)
        }
        deeplField.stringValue = s.deeplApiKey
        geminiKeyField.stringValue = s.geminiApiKey
        geminiModelField.stringValue = s.geminiModel
        openaiKeyField.stringValue = s.openaiApiKey
        openaiModelField.stringValue = s.openaiModel
        openaiUrlField.stringValue = s.openaiBaseURL
        fallbackCheckbox.state = s.fallbackToFreeOnError ? .on : .off
        savedHintLabel.stringValue = "API 키는 이 Mac 내부에만 저장됩니다."
    }

    @objc private func saveClicked() {
        let s = AppSettings.shared
        let idx = enginePopup.indexOfSelectedItem
        if idx >= 0 && idx < TranslationEngine.allCases.count {
            s.engine = TranslationEngine.allCases[idx]
        }
        s.deeplApiKey = deeplField.stringValue
        s.geminiApiKey = geminiKeyField.stringValue
        s.geminiModel = geminiModelField.stringValue
        s.openaiApiKey = openaiKeyField.stringValue
        s.openaiModel = openaiModelField.stringValue
        s.openaiBaseURL = openaiUrlField.stringValue
        s.fallbackToFreeOnError = (fallbackCheckbox.state == .on)

        savedHintLabel.stringValue = "저장되었습니다!"
        onSave?()
        window?.orderOut(nil)
    }

    @objc private func closeClicked() {
        window?.orderOut(nil)
    }
}

// MARK: - Custom TextView (Cmd+Return triggers translate)

final class SourceTextView: NSTextView {
    var onCommandEnter: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.contains(.command) && (event.keyCode == 36 || event.keyCode == 76) {
            onCommandEnter?()
            return
        }
        super.keyDown(with: event)
    }
}

// MARK: - Global Hotkey Manager (Carbon)

final class HotKeyManager {
    static let shared = HotKeyManager()
    private var hotKeyRefs: [UInt32: EventHotKeyRef] = [:]
    private var handlers: [UInt32: () -> Void] = [:]
    private var eventHandlerRef: EventHandlerRef?

    private init() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, event, _) -> OSStatus in
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                if status == noErr {
                    HotKeyManager.shared.handle(id: hotKeyID.id)
                }
                return noErr
            },
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )
    }

    func register(id: UInt32, keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        if let existing = hotKeyRefs[id] {
            UnregisterEventHotKey(existing)
        }
        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x4B4B4D47), id: id) // 'KKMG'
        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &ref)
        if status == noErr, let ref = ref {
            hotKeyRefs[id] = ref
            handlers[id] = handler
        }
    }

    private func handle(id: UInt32) {
        DispatchQueue.main.async {
            self.handlers[id]?()
        }
    }
}

// MARK: - Main Controller

final class KkamagwiController: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem!
    private let statusMenu = NSMenu()
    private let translator = TranslatorService()
    private let settingsController = SettingsWindowController()
    private let synthesizer = AVSpeechSynthesizer()

    private var panel: NSPanel!
    private var sourcePopup: NSPopUpButton!
    private var targetPopup: NSPopUpButton!
    private var pinButton: NSButton!
    private var detectedLabel: NSTextField!
    private var statusLabel: NSTextField!
    private var sourceScrollView: NSScrollView!
    private var resultScrollView: NSScrollView!
    private var sourceTextView: SourceTextView!
    private var resultTextView: NSTextView!

    private var isPinned: Bool = true
    private var doubleCopyEnabled: Bool = true
    private var doubleCopyMenuItem: NSMenuItem!
    private var pasteboardTimer: Timer?
    private var lastPasteboardChangeCount: Int = NSPasteboard.general.changeCount
    private var lastCopiedText: String = ""
    private var lastCopyTime: Date = .distantPast
    private var suppressPasteboardUntil: Date = .distantPast
    private var lastDetectedLang: String = "en"
    private var lastEffectiveTargetLang: String = "ko"
    private var currentTaskCounter: Int = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        settingsController.onSave = { [weak self] in
            self?.translator.clearCache()
            self?.updatePanelTitle()
            if let text = self?.sourceTextView.string.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                self?.performTranslation()
            }
        }
        setupStatusItem()
        setupPanel()
        registerGlobalHotKeys()
        startPasteboardMonitor()
        showPanel(focusSource: true)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard let scheme = url.scheme?.lowercased(),
                  scheme == "kkamagwi" || scheme == "crowtranslate" else { continue }
            if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let text = comps.queryItems?.first(where: { $0.name == "text" })?.value {
                let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty {
                    suppressPasteboardUntil = Date().addingTimeInterval(1.2)
                    lastCopyTime = .distantPast
                    lastPasteboardChangeCount = NSPasteboard.general.changeCount
                    showPanel(focusSource: false)
                    sourceTextView.string = cleaned
                    performTranslation()
                    return
                }
            }
        }
    }

    private func updatePanelTitle() {
        let eng = AppSettings.shared.engine
        panel.title = "Kkamagwi · \(eng.shortName)"
    }

    // MARK: - Menu Bar

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            if let img = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: "Kkamagwi") {
                img.isTemplate = true
                button.image = img
            } else {
                button.title = "🐦"
            }
            button.toolTip = "Kkamagwi (⌘C×2 또는 ⌃⇧E 번역 / ⌃⇧O OCR / ⌃⇧C 창)"
        }

        statusMenu.delegate = self

        let openItem = NSMenuItem(title: "번역 창 열기 / 닫기 (⌃⇧C)", action: #selector(togglePanelAction), keyEquivalent: "")
        openItem.target = self
        statusMenu.addItem(openItem)

        let selItem = NSMenuItem(title: "선택 / 클립보드 번역 (⌃⇧E)", action: #selector(translateSelectionAction), keyEquivalent: "")
        selItem.target = self
        statusMenu.addItem(selItem)

        let ocrItem = NSMenuItem(title: "화면 영역 캡처 OCR 번역 (⌃⇧O)", action: #selector(captureOCRAction), keyEquivalent: "")
        ocrItem.target = self
        statusMenu.addItem(ocrItem)

        statusMenu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "설정 (API 키 · 번역 엔진)...", action: #selector(openSettingsAction), keyEquivalent: ",")
        settingsItem.target = self
        statusMenu.addItem(settingsItem)

        doubleCopyMenuItem = NSMenuItem(title: "⌘C 두 번 빠르게 눌러 번역", action: #selector(toggleDoubleCopy), keyEquivalent: "")
        doubleCopyMenuItem.target = self
        doubleCopyMenuItem.state = .on
        statusMenu.addItem(doubleCopyMenuItem)

        let accessItem = NSMenuItem(title: "손쉬운 사용 권한 설정 열기", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        accessItem.target = self
        statusMenu.addItem(accessItem)

        statusMenu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Kkamagwi 종료", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        statusMenu.addItem(quitItem)

        statusItem.menu = statusMenu
    }

    // MARK: - Compact Floating Window UI (400 x 310)

    private func setupPanel() {
        let initialWidth: CGFloat = 400
        let initialHeight: CGFloat = 310
        let rect = NSRect(x: 0, y: 0, width: initialWidth, height: initialHeight)

        panel = NSPanel(
            contentRect: rect,
            styleMask: [.titled, .closable, .resizable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        updatePanelTitle()
        panel.minSize = NSSize(width: 330, height: 230)
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.delegate = self

        positionPanelNearMouse()

        let contentView = NSView(frame: rect)
        panel.contentView = contentView

        sourcePopup = NSPopUpButton()
        sourcePopup.controlSize = .small
        sourcePopup.font = NSFont.systemFont(ofSize: 11)
        sourcePopup.translatesAutoresizingMaskIntoConstraints = false
        for lang in sourceLanguages { sourcePopup.addItem(withTitle: lang.label) }
        sourcePopup.selectItem(at: 0)
        sourcePopup.target = self
        sourcePopup.action = #selector(languageChanged)

        let swapButton = NSButton(title: "⇄", target: self, action: #selector(swapLanguages))
        swapButton.bezelStyle = .rounded
        swapButton.controlSize = .small
        swapButton.translatesAutoresizingMaskIntoConstraints = false
        swapButton.toolTip = "언어 바꾸기"

        targetPopup = NSPopUpButton()
        targetPopup.controlSize = .small
        targetPopup.font = NSFont.systemFont(ofSize: 11)
        targetPopup.translatesAutoresizingMaskIntoConstraints = false
        for lang in targetLanguages { targetPopup.addItem(withTitle: lang.label) }
        targetPopup.selectItem(at: 0)
        targetPopup.target = self
        targetPopup.action = #selector(languageChanged)

        let ocrButton = NSButton(title: "OCR", target: self, action: #selector(captureOCRAction))
        ocrButton.bezelStyle = .rounded
        ocrButton.controlSize = .small
        ocrButton.translatesAutoresizingMaskIntoConstraints = false
        ocrButton.toolTip = "화면 캡처 OCR 번역 (⌃⇧O)"

        let settingsBtn = NSButton(title: "⚙️", target: self, action: #selector(openSettingsAction))
        settingsBtn.bezelStyle = .rounded
        settingsBtn.controlSize = .small
        settingsBtn.translatesAutoresizingMaskIntoConstraints = false
        settingsBtn.toolTip = "API 키 · 엔진 설정"

        pinButton = NSButton(title: "📌", target: self, action: #selector(togglePin))
        pinButton.bezelStyle = .rounded
        pinButton.controlSize = .small
        pinButton.setButtonType(.pushOnPushOff)
        pinButton.state = .on
        pinButton.translatesAutoresizingMaskIntoConstraints = false
        pinButton.toolTip = "항상 위에 고정"

        let topSpacer = NSView()
        topSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let topBar = NSStackView(views: [sourcePopup, swapButton, targetPopup, topSpacer, ocrButton, settingsBtn, pinButton])
        topBar.orientation = .horizontal
        topBar.spacing = 4
        topBar.alignment = .centerY
        topBar.translatesAutoresizingMaskIntoConstraints = false

        let srcTitle = NSTextField(labelWithString: "원문")
        srcTitle.font = NSFont.boldSystemFont(ofSize: 11)

        detectedLabel = NSTextField(labelWithString: "")
        detectedLabel.font = NSFont.systemFont(ofSize: 10)
        detectedLabel.textColor = .secondaryLabelColor
        detectedLabel.lineBreakMode = .byTruncatingTail
        detectedLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let speakSrcBtn = NSButton(title: "🔊", target: self, action: #selector(speakSource))
        speakSrcBtn.bezelStyle = .rounded
        speakSrcBtn.controlSize = .mini

        let clearBtn = NSButton(title: "지움", target: self, action: #selector(clearAll))
        clearBtn.bezelStyle = .rounded
        clearBtn.controlSize = .mini

        let translateBtn = NSButton(title: "번역", target: self, action: #selector(translateNowAction))
        translateBtn.bezelStyle = .rounded
        translateBtn.controlSize = .mini
        translateBtn.keyEquivalent = "\r"
        translateBtn.keyEquivalentModifierMask = .command

        let srcSpacer = NSView()
        srcSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let srcHeader = NSStackView(views: [srcTitle, detectedLabel, srcSpacer, speakSrcBtn, clearBtn, translateBtn])
        srcHeader.orientation = .horizontal
        srcHeader.spacing = 4
        srcHeader.alignment = .centerY
        srcHeader.translatesAutoresizingMaskIntoConstraints = false

        let initScrollRect = NSRect(x: 0, y: 0, width: initialWidth - 20, height: 95)
        sourceScrollView = NSScrollView(frame: initScrollRect)
        sourceScrollView.hasVerticalScroller = true
        sourceScrollView.hasHorizontalScroller = false
        sourceScrollView.borderType = .bezelBorder
        sourceScrollView.translatesAutoresizingMaskIntoConstraints = false

        let srcContentSize = sourceScrollView.contentSize
        sourceTextView = SourceTextView(frame: NSRect(origin: .zero, size: srcContentSize))
        sourceTextView.minSize = NSSize(width: 0, height: srcContentSize.height)
        sourceTextView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        sourceTextView.isEditable = true
        sourceTextView.isSelectable = true
        sourceTextView.isRichText = false
        sourceTextView.allowsUndo = true
        sourceTextView.font = NSFont.systemFont(ofSize: 13)
        sourceTextView.textContainerInset = NSSize(width: 6, height: 6)
        sourceTextView.isVerticallyResizable = true
        sourceTextView.isHorizontallyResizable = false
        sourceTextView.autoresizingMask = [.width]
        sourceTextView.textContainer?.containerSize = NSSize(width: srcContentSize.width, height: CGFloat.greatestFiniteMagnitude)
        sourceTextView.textContainer?.widthTracksTextView = true
        sourceTextView.onCommandEnter = { [weak self] in self?.performTranslation() }
        sourceScrollView.documentView = sourceTextView
        let srcScroll = sourceScrollView!

        let resTitle = NSTextField(labelWithString: "번역")
        resTitle.font = NSFont.boldSystemFont(ofSize: 11)

        statusLabel = NSTextField(labelWithString: "")
        statusLabel.font = NSFont.systemFont(ofSize: 10)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.lineBreakMode = .byTruncatingTail
        statusLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let speakResBtn = NSButton(title: "🔊", target: self, action: #selector(speakResult))
        speakResBtn.bezelStyle = .rounded
        speakResBtn.controlSize = .mini

        let copyBtn = NSButton(title: "복사", target: self, action: #selector(copyResult))
        copyBtn.bezelStyle = .rounded
        copyBtn.controlSize = .mini

        let resSpacer = NSView()
        resSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let resHeader = NSStackView(views: [resTitle, statusLabel, resSpacer, speakResBtn, copyBtn])
        resHeader.orientation = .horizontal
        resHeader.spacing = 4
        resHeader.alignment = .centerY
        resHeader.translatesAutoresizingMaskIntoConstraints = false

        resultScrollView = NSScrollView(frame: initScrollRect)
        resultScrollView.hasVerticalScroller = true
        resultScrollView.hasHorizontalScroller = false
        resultScrollView.borderType = .bezelBorder
        resultScrollView.translatesAutoresizingMaskIntoConstraints = false

        let resContentSize = resultScrollView.contentSize
        resultTextView = NSTextView(frame: NSRect(origin: .zero, size: resContentSize))
        resultTextView.minSize = NSSize(width: 0, height: resContentSize.height)
        resultTextView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        resultTextView.isEditable = false
        resultTextView.isSelectable = true
        resultTextView.isRichText = false
        resultTextView.font = NSFont.systemFont(ofSize: 13)
        resultTextView.textContainerInset = NSSize(width: 6, height: 6)
        resultTextView.isVerticallyResizable = true
        resultTextView.isHorizontallyResizable = false
        resultTextView.autoresizingMask = [.width]
        resultTextView.textContainer?.containerSize = NSSize(width: resContentSize.width, height: CGFloat.greatestFiniteMagnitude)
        resultTextView.textContainer?.widthTracksTextView = true
        resultScrollView.documentView = resultTextView
        let resScroll = resultScrollView!

        let hintLabel = NSTextField(labelWithString: "⌘C×2 · ⌃⇧E 번역 · ⌃⇧O OCR · ⌃⇧C 창 · ⚙️ API")
        hintLabel.font = NSFont.systemFont(ofSize: 10)
        hintLabel.textColor = .tertiaryLabelColor
        hintLabel.lineBreakMode = .byTruncatingTail
        hintLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        hintLabel.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(topBar)
        contentView.addSubview(srcHeader)
        contentView.addSubview(srcScroll)
        contentView.addSubview(resHeader)
        contentView.addSubview(resScroll)
        contentView.addSubview(hintLabel)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            topBar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            topBar.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),

            srcHeader.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 6),
            srcHeader.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            srcHeader.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),

            srcScroll.topAnchor.constraint(equalTo: srcHeader.bottomAnchor, constant: 4),
            srcScroll.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            srcScroll.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            srcScroll.heightAnchor.constraint(equalTo: resScroll.heightAnchor, multiplier: 0.85),

            resHeader.topAnchor.constraint(equalTo: srcScroll.bottomAnchor, constant: 6),
            resHeader.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            resHeader.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),

            resScroll.topAnchor.constraint(equalTo: resHeader.bottomAnchor, constant: 4),
            resScroll.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            resScroll.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),

            hintLabel.topAnchor.constraint(equalTo: resScroll.bottomAnchor, constant: 5),
            hintLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            hintLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            hintLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -7),
        ])

        panel.setContentSize(NSSize(width: initialWidth, height: initialHeight))
        panel.contentView?.layoutSubtreeIfNeeded()
        syncTextViewWidths()
    }

    private func syncTextViewWidths() {
        for (scroll, tv) in [(sourceScrollView, sourceTextView as NSTextView?), (resultScrollView, resultTextView)] {
            guard let scroll = scroll, let tv = tv else { continue }
            let w = max(100, scroll.contentSize.width)
            let h = max(scroll.contentSize.height, tv.frame.height)
            tv.minSize = NSSize(width: w, height: scroll.contentSize.height)
            tv.setFrameSize(NSSize(width: w, height: h))
            tv.textContainer?.containerSize = NSSize(width: w - tv.textContainerInset.width * 2, height: CGFloat.greatestFiniteMagnitude)
            if let tc = tv.textContainer {
                tv.layoutManager?.ensureLayout(for: tc)
            }
        }
    }

    func windowDidResize(_ notification: Notification) {
        syncTextViewWidths()
    }

    // MARK: - Global Hotkeys (Control + Shift)

    private func registerGlobalHotKeys() {
        let ctrlShift = UInt32(controlKey | shiftKey)
        HotKeyManager.shared.register(id: 1, keyCode: 14, modifiers: ctrlShift) { [weak self] in
            self?.translateSelectionAction()
        }
        HotKeyManager.shared.register(id: 2, keyCode: 31, modifiers: ctrlShift) { [weak self] in
            self?.captureOCRAction()
        }
        HotKeyManager.shared.register(id: 3, keyCode: 8, modifiers: ctrlShift) { [weak self] in
            self?.togglePanelAction()
        }
    }

    // MARK: - Double Cmd+C Monitor (PopClip-safe)

    private func startPasteboardMonitor() {
        lastPasteboardChangeCount = NSPasteboard.general.changeCount
        pasteboardTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
            self?.checkPasteboardForDoubleCopy()
        }
        if let timer = pasteboardTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func checkPasteboardForDoubleCopy() {
        guard doubleCopyEnabled else { return }
        let pb = NSPasteboard.general
        let currentCount = pb.changeCount
        guard currentCount != lastPasteboardChangeCount else { return }
        let delta = currentCount - lastPasteboardChangeCount
        lastPasteboardChangeCount = currentCount

        let now = Date()
        if now < suppressPasteboardUntil || delta > 1 {
            lastCopyTime = .distantPast
            return
        }
        if let types = pb.types {
            for t in types {
                let raw = t.rawValue.lowercased()
                if raw.contains("transient") || raw.contains("autogenerated") || raw.contains("popclip") {
                    lastCopyTime = .distantPast
                    return
                }
            }
        }

        guard let text = pb.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            return
        }

        let dt = now.timeIntervalSince(lastCopyTime)
        if text == lastCopiedText && dt >= 0.08 && dt <= 0.85 {
            lastCopyTime = .distantPast
            showPanel(focusSource: false)
            sourceTextView.string = text
            performTranslation()
        } else {
            lastCopiedText = text
            lastCopyTime = now
        }
    }

    @objc private func toggleDoubleCopy() {
        doubleCopyEnabled.toggle()
        doubleCopyMenuItem.state = doubleCopyEnabled ? .on : .off
        lastPasteboardChangeCount = NSPasteboard.general.changeCount
    }

    // MARK: - Selection Capture

    private func getSelectedTextViaAccessibility() -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let systemWide = AXUIElementCreateSystemWide()
        var focusedApp: CFTypeRef?
        guard AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &focusedApp) == .success,
              let appElement = focusedApp else {
            return nil
        }

        var focusedUI: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement as! AXUIElement, kAXFocusedUIElementAttribute as CFString, &focusedUI) == .success,
              let uiElement = focusedUI else {
            return nil
        }

        var selectedText: CFTypeRef?
        if AXUIElementCopyAttributeValue(uiElement as! AXUIElement, kAXSelectedTextAttribute as CFString, &selectedText) == .success,
           let text = selectedText as? String,
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return text
        }
        return nil
    }

    private func waitForModifiersReleased(maxWait: TimeInterval = 0.35, completion: @escaping () -> Void) {
        let deadline = Date().addingTimeInterval(maxWait)
        func poll() {
            let flags = CGEventSource.flagsState(.combinedSessionState)
            let held = flags.contains(.maskControl) || flags.contains(.maskShift) || flags.contains(.maskAlternate)
            if !held || Date() >= deadline {
                completion()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { poll() }
            }
        }
        poll()
    }

    private func simulateCommandCAndRead(completion: @escaping (String?, Bool) -> Void) {
        let pb = NSPasteboard.general
        let beforeCount = pb.changeCount
        let savedString = pb.string(forType: .string)

        guard AXIsProcessTrusted() else {
            completion(savedString, false)
            return
        }

        waitForModifiersReleased { [weak self] in
            if let src = CGEventSource(stateID: .hidSystemState) {
                let keyDown = CGEvent(keyboardEventSource: src, virtualKey: 8, keyDown: true)
                let keyUp = CGEvent(keyboardEventSource: src, virtualKey: 8, keyDown: false)
                keyDown?.flags = .maskCommand
                keyUp?.flags = .maskCommand
                keyDown?.post(tap: .cgSessionEventTap)
                keyUp?.post(tap: .cgSessionEventTap)
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                let afterCount = pb.changeCount
                if afterCount != beforeCount, let newText = pb.string(forType: .string) {
                    if let saved = savedString {
                        pb.clearContents()
                        pb.setString(saved, forType: .string)
                    }
                    self?.lastPasteboardChangeCount = pb.changeCount
                    completion(newText, true)
                } else {
                    completion(savedString, true)
                }
            }
        }
    }

    // MARK: - Screen OCR (screencapture + Apple Vision)

    @objc private func captureOCRAction() {
        let tempPath = "/tmp/kkamagwi_ocr_\(UUID().uuidString).png"
        let wasVisible = panel.isVisible
        if wasVisible { panel.orderOut(nil) }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            proc.arguments = ["-i", "-x", tempPath]
            do {
                try proc.run()
                proc.waitUntilExit()
            } catch {
                DispatchQueue.main.async {
                    self?.showPanel(focusSource: false)
                    self?.statusLabel.stringValue = "캡처 실패"
                }
                return
            }

            guard FileManager.default.fileExists(atPath: tempPath),
                  let nsImage = NSImage(contentsOfFile: tempPath),
                  let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                try? FileManager.default.removeItem(atPath: tempPath)
                DispatchQueue.main.async {
                    if wasVisible { self?.showPanel(focusSource: false) }
                }
                return
            }
            try? FileManager.default.removeItem(atPath: tempPath)

            let request = VNRecognizeTextRequest { [weak self] req, err in
                let lines: [String]
                if let observations = req.results as? [VNRecognizedTextObservation] {
                    lines = observations.compactMap { $0.topCandidates(1).first?.string }
                } else {
                    lines = []
                }
                let extracted = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

                DispatchQueue.main.async {
                    self?.showPanel(focusSource: false)
                    if let err = err {
                        self?.statusLabel.stringValue = "OCR 오류: \(err.localizedDescription)"
                    } else if extracted.isEmpty {
                        self?.statusLabel.stringValue = "글자를 찾지 못함"
                    } else {
                        self?.sourceTextView.string = extracted
                        self?.performTranslation()
                    }
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["ko-KR", "en-US", "ja-JP", "zh-Hans", "zh-Hant"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    self?.showPanel(focusSource: false)
                    self?.statusLabel.stringValue = "OCR 실패"
                }
            }
        }
    }

    // MARK: - Window Positioning & Actions

    private func positionPanelNearMouse() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        let size = panel.frame.size
        let offset: CGFloat = 16

        var x = mouse.x + offset
        var y = mouse.y - size.height - offset

        if let vf = screen?.visibleFrame {
            if x + size.width > vf.maxX - 8 {
                x = mouse.x - size.width - offset
            }
            if y < vf.minY + 8 {
                y = mouse.y + offset
            }
            x = max(vf.minX + 8, min(x, vf.maxX - size.width - 8))
            y = max(vf.minY + 8, min(y, vf.maxY - size.height - 8))
        }

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func showPanel(focusSource: Bool) {
        panel.level = isPinned ? .floating : .normal
        positionPanelNearMouse()
        panel.makeKeyAndOrderFront(nil)
        panel.contentView?.layoutSubtreeIfNeeded()
        syncTextViewWidths()
        NSApp.activate(ignoringOtherApps: true)
        if focusSource {
            panel.makeFirstResponder(sourceTextView)
        }
    }

    @objc private func openSettingsAction() {
        settingsController.show()
    }

    @objc private func togglePanelAction() {
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            showPanel(focusSource: true)
        }
    }

    @objc private func translateSelectionAction() {
        if let axText = getSelectedTextViaAccessibility() {
            showPanel(focusSource: false)
            sourceTextView.string = axText
            performTranslation()
            return
        }

        simulateCommandCAndRead { [weak self] text, hasAccessibility in
            guard let self = self else { return }
            self.showPanel(focusSource: false)
            if let text = text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                self.sourceTextView.string = text
                self.performTranslation()
                if !hasAccessibility {
                    self.statusLabel.stringValue = "클립보드 번역 (드래그는 PopClip 또는 ⌘C×2)"
                }
            } else {
                self.panel.makeFirstResponder(self.sourceTextView)
                self.statusLabel.stringValue = "PopClip 클릭 또는 ⌘C 두 번"
            }
        }
    }

    @objc private func translateNowAction() {
        performTranslation()
    }

    @objc private func languageChanged() {
        if !sourceTextView.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            performTranslation()
        }
    }

    @objc private func swapLanguages() {
        let srcCode = sourceLanguages[sourcePopup.indexOfSelectedItem].code
        let tgtCode = targetLanguages[targetPopup.indexOfSelectedItem].code
        let newSrcCode = (tgtCode == "smart") ? lastEffectiveTargetLang : tgtCode
        let newTgtCode = (srcCode == "auto") ? lastDetectedLang : srcCode

        if let sIdx = sourceLanguages.firstIndex(where: { $0.code == newSrcCode }) {
            sourcePopup.selectItem(at: sIdx)
        }
        if let tIdx = targetLanguages.firstIndex(where: { $0.code == newTgtCode }) {
            targetPopup.selectItem(at: tIdx)
        }

        let currentRes = resultTextView.string.components(separatedBy: "\n\n─── 사전 ───").first ?? ""
        if !currentRes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sourceTextView.string = currentRes
            performTranslation()
        }
    }

    @objc private func togglePin() {
        isPinned = (pinButton.state == .on)
        panel.level = isPinned ? .floating : .normal
    }

    @objc private func clearAll() {
        sourceTextView.string = ""
        resultTextView.string = ""
        detectedLabel.stringValue = ""
        statusLabel.stringValue = ""
        panel.makeFirstResponder(sourceTextView)
    }

    @objc private func copyResult() {
        let mainText = resultTextView.string.components(separatedBy: "\n\n─── 사전 ───").first ?? resultTextView.string
        guard !mainText.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(mainText, forType: .string)
        lastPasteboardChangeCount = pb.changeCount
        statusLabel.stringValue = "복사됨"
    }

    @objc private func speakSource() {
        let text = sourceTextView.string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let srcCode = sourceLanguages[sourcePopup.indexOfSelectedItem].code
        let code = (srcCode == "auto") ? lastDetectedLang : srcCode
        speak(text: text, langCode: code)
    }

    @objc private func speakResult() {
        let mainText = (resultTextView.string.components(separatedBy: "\n\n─── 사전 ───").first ?? resultTextView.string)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mainText.isEmpty else { return }
        speak(text: mainText, langCode: lastEffectiveTargetLang)
    }

    private func speak(text: String, langCode: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: speechLocale(for: langCode))
        synthesizer.speak(utterance)
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Translation Execution

    private func performTranslation() {
        let text = sourceTextView.string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            resultTextView.string = ""
            statusLabel.stringValue = ""
            return
        }

        let srcCode = sourceLanguages[sourcePopup.indexOfSelectedItem].code
        let tgtCode = targetLanguages[targetPopup.indexOfSelectedItem].code

        currentTaskCounter += 1
        let taskID = currentTaskCounter
        statusLabel.stringValue = "번역 중..."

        translator.translate(text: text, sourceLang: srcCode, targetLang: tgtCode) { [weak self] result in
            guard let self = self, taskID == self.currentTaskCounter else { return }
            switch result {
            case .success(let res):
                self.lastDetectedLang = res.detectedSourceLang
                self.lastEffectiveTargetLang = res.effectiveTargetLang

                self.detectedLabel.stringValue = "\(languageName(for: res.detectedSourceLang)) → \(languageName(for: res.effectiveTargetLang))"

                var display = res.translatedText
                if !res.dictionaryLines.isEmpty {
                    display += "\n\n─── 사전 ───\n" + res.dictionaryLines.joined(separator: "\n")
                }
                self.resultTextView.string = display
                self.syncTextViewWidths()
                self.sourceTextView.scrollToBeginningOfDocument(nil)
                self.resultTextView.scrollToBeginningOfDocument(nil)
                self.statusLabel.stringValue = res.engineLabel.isEmpty ? "완료" : "완료 · \(res.engineLabel)"

            case .failure(let error):
                self.statusLabel.stringValue = error.localizedDescription
            }
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = KkamagwiController()
app.delegate = controller
app.run()
