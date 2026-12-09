//
//  Variant.swift
//
//  CotEditor
//  https://coteditor.com
//
//  Created by davidenderson on 2026-12-08.
//
//  ---------------------------------------------------------------------------
//
//  © 2026 davidenderson
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  https://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import AppKit

/// Information about this modified version of CotEditor.
///
/// The application name itself is the localized `CFBundleName` in `Localizables/InfoPlist.xcstrings`.
enum Variant {
    
    /// Replaces "CotEditor" with the application name in the About, Hide, and Quit items of the application menu.
    ///
    /// - Parameter mainMenu: The main menu of the application.
    @MainActor static func applyApplicationName(to mainMenu: NSMenu?) {
        
        let applicationName = Bundle.main.bundleName
        let actions = [
            #selector(AppDelegate.showAboutPanel),
            #selector(NSApplication.hide),
            #selector(NSApplication.terminate),
        ]
        
        guard
            applicationName != "CotEditor",
            let items = mainMenu?.items.first?.submenu?.items
        else { return }
        
        for item in items {
            guard let action = item.action, actions.contains(action) else { continue }
            
            item.title = item.title.replacing("CotEditor", with: applicationName)
        }
    }
}
