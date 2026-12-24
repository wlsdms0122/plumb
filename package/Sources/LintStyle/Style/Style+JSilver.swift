//
//  Style+JSilver.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

extension Style {
    /// The style of JSilver.
    public static let jsilver = Style(
        languages: [
            SwiftLanguage()
        ],
        rules: [
            FolderKind.self,
            RootSource.self,
            PartInGroup.self,
            ExtensionPlace.self,
            OutsideExtension.self,
            ErrorInModel.self,
            ServiceFolder.self,
            SiblingCycle.self,
            TierDirection.self,
            RootFolderCase.self,
            RootPackage.self,
            OneType.self,
            FileName.self,
            NestedTypeOrder.self,
            ExtensionFile.self,
            ExtensionFeatureName.self,
            OwnExtension.self,
            PrivateExtension.self,
            EssentialExtension.self,
            CollectionExtension.self,
            ValueConformance.self,
            LiteralConformance.self,
            ScatteredConformance.self,
            WideAccess.self,
            UnchangedVariable.self,
            MarkOrder.self,
            MissingMark.self,
            NeedlessMark.self,
            MarkSpacing.self,
            MarkMember.self,
            DeinitializerLast.self,
            FileHeader.self,
            HeaderTarget.self,
            HeaderAuthor.self,
            ToolSignature.self,
            ImportOrder.self,
            Abbreviation.self,
            SingleLetter.self,
            NameCase.self,
            TypePlural.self,
            KeywordEscape.self,
            ErrorCaseVerb.self,
            ErrorCaseDomain.self,
            ExplicitInternal.self,
            PackageAccess.self,
            PublicSurface.self,
            PublishedSetter.self,
            LineLength.self,
            TrailingComma.self,
            Semicolon.self,
            BlankLineIndentation.self,
            BracketIndentation.self,
            OpeningBrace.self,
            SignatureLayout.self,
            CreationLayout.self,
            GuardCondition.self,
            GuardElse.self,
            ReturnSpacing.self,
            TrailingClosure.self,
            ClosureLabel.self,
            CaseLet.self,
            ForceUnwrap.self,
            Trap.self,
            UnownedSelf.self,
            SharedInstance.self,
            AmbientValue.self,
            StaticBehavior.self,
            ViewHelperRead.self,
            DeprecatedDeclaration.self,
            OldForm.self,
            CommentLength.self,
            SpecificationCitation.self,
            DiagnosticLanguage.self,
            TextLanguage.self,
            ReadmeLanguage.self,
            EmDash.self,
            SectionSign.self,
            WrappedParagraph.self,
            BoldDensity.self,
            ClosingRemark.self,
            AwkwardWord.self
        ]
    )
}
