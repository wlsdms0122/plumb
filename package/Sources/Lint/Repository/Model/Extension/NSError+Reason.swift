//
//  NSError+Reason.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

extension NSError {
    /// Why the system refuses something, in its own words where it has them.
    var systemReason: String {
        let cause = userInfo[NSUnderlyingErrorKey] as? NSError ?? self
        
        return cause.domain == NSPOSIXErrorDomain
            ? String(cString: strerror(Int32(cause.code)))
            : localizedDescription
    }
}
