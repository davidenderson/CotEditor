//
//  VariantTests.swift
//  Tests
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
import Testing
import SyntaxFormat
@testable import CotEditor

@MainActor struct VariantTests {
    
    @Test func applicationName() {
        
        #expect(Bundle.main.bundleName != "CotEditor")
    }
    
    
    @Test func renameApplicationMenuItems() {
        
        let applicationMenu = NSMenu(title: "CotEditor")
        applicationMenu.addItem(withTitle: "About CotEditor", action: #selector(AppDelegate.showAboutPanel), keyEquivalent: "")
        applicationMenu.addItem(withTitle: "Donate to CotEditor…", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        applicationMenu.addItem(withTitle: "Hide CotEditor", action: #selector(NSApplication.hide), keyEquivalent: "h")
        applicationMenu.addItem(withTitle: "Quit CotEditor", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        let mainMenu = NSMenu(title: "Main Menu")
        mainMenu.addItem(withTitle: "CotEditor", action: nil, keyEquivalent: "").submenu = applicationMenu
        
        Variant.applyApplicationName(to: mainMenu)
        
        let name = Bundle.main.bundleName
        #expect(applicationMenu.items.map(\.title) == ["About \(name)", "Donate to CotEditor…", "Hide \(name)", "Quit \(name)"])
    }
    
    
    @Test func renamedMainMenu() throws {
        
        let titles = try #require(NSApp.mainMenu?.items.first?.submenu).items.map(\.title)
        let name = Bundle.main.bundleName
        
        #expect(titles.contains("About \(name)"))
        #expect(titles.contains("Hide \(name)"))
        #expect(titles.contains("Quit \(name)"))
    }
    
    
    @Test func mapAPIExtensionToPHPSyntax() throws {
        
        let url = try #require(Bundle.main.url(forResource: "SyntaxMap", withExtension: "json"))
        let maps = try JSONDecoder().decode([String: Syntax.FileMap].self, from: Data(contentsOf: url))
        
        #expect(maps["PHP"]?.extensions?.contains("api") == true)
        #expect(maps.filter { $0.value.extensions?.contains("api") == true }.keys.sorted() == ["PHP"])
    }
    
    
    @Test func declareAPIFileType() throws {
        
        let declarations = try #require(Bundle.main.object(forInfoDictionaryKey: "UTExportedTypeDeclarations") as? [[String: Any]])
        let declaration = try #require(declarations.first { $0["UTTypeIdentifier"] as? String == "com.github.davidenderson.php-api" })
        let tags = declaration["UTTypeTagSpecification"] as? [String: [String]]
        
        #expect(declaration["UTTypeConformsTo"] as? [String] == ["public.php-script"])
        #expect(tags?["public.filename-extension"] == ["api"])
    }
}
