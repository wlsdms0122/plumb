//
//  CommentLanguage.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct CommentLanguage: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "comment-language",
        sentence: "A comment is in English.",
        reason: "Code is in English, and a comment is read with it. Two languages in one file are read as two texts.",
        limitation: """
            It knows a language by its letters, so one written in Latin letters is not found, and neither is a comment \
            of one or two words. One that names a word of another language, or quotes it, is English.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        /// 화면에 보이는 페이지 하나.
                        struct Page {
                            let width: Int // 단위는 point 이고 0 이 아니다
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    /// The title is 결제 완료 where the page is the last one.
                    struct Page {
                        /// `"다음 장으로 넘어가기 버튼"` is read aloud for it.
                        let label = "다음 장으로 넘어가기 버튼"
                        // ㄱ ㄴ ㄷ ㄹ
                        let keys = 4
                    }
                    """
            ])
        ]
    )
    
    static let standard: CommentLanguage? = CommentLanguage()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        file.comments
            .filter { LanguageDetector().isForeign($0.texts) }
            .map { comment in
                Finding(Location(file.path, line: comment.line), "the comment is not in English; write it in English")
            }
    }
    
    // MARK: - Private
}
