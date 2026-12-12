//
//  CopyOnSelectTests.swift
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
import LineEnding
import Shortcut
@testable import CotEditor

@MainActor struct CopyOnSelectTests {
    
    // MARK: Copying
    
    @Test func copySelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func doNotCopyWhenDisabled() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        editor.textView.copiesOnSelect = false
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func doNotCopyEmptySelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 0)
        editor.textView.copySelectionOnSelect()
        
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    // MARK: Restoring
    
    @Test func restoreWhenPastingOverCopiedSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        
        #expect(editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "previous")
        
        // the restored contents stay
        #expect(!editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func restorePreviousSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.selectedRange = NSRange(location: 10, length: 3)
        editor.textView.copySelectionOnSelect()
        #expect(editor.pasteboard.string(forType: .string) == "def")
        
        #expect(editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func copyingSameSelectionKeepsPreviousContents() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.copySelectionOnSelect()
        
        #expect(editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func doNotRestoreAfterSelectionChange() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.selectedRange = NSRange(location: 0, length: 0)
        
        #expect(!editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func doNotRestoreAfterTextChange() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.textStorage?.replaceCharacters(in: NSRange(location: 6, length: 3), with: "xyz")
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        
        #expect(!editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func doNotRestoreAfterClipboardChange() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.pasteboard.clearContents()
        editor.pasteboard.setString("other", forType: .string)
        
        #expect(!editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "other")
    }
    
    
    @Test func doNotRestoreEmptyClipboard() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        editor.pasteboard.clearContents()
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        
        #expect(!editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func restoreAllTypes() throws {
        
        let customType = NSPasteboard.PasteboardType("com.github.davidenderson.CotEditor.test")
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        editor.pasteboard.clearContents()
        editor.pasteboard.declareTypes([.string, customType], owner: nil)
        editor.pasteboard.setString("plain", forType: .string)
        editor.pasteboard.setData(Data([1, 2, 3]), forType: customType)
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        #expect(editor.pasteboard.data(forType: customType) == nil)
        
        #expect(editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "plain")
        #expect(editor.pasteboard.data(forType: customType) == Data([1, 2, 3]))
    }
    
    
    // MARK: Typing Over
    
    @Test func restoreWhenTypingOverCopiedSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        #expect(editor.pasteboard.string(forType: .string) == "abc")
        
        try editor.typeKey("x", keyCode: 7)
        
        #expect(editor.textView.string == "first\nx def\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func restoreWhenDeletingCopiedSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        
        try editor.typeKey("\u{7F}", keyCode: 51)  // Delete
        
        #expect(editor.textView.string == "first\n def\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test(arguments: [("\u{7F}", UInt16(51)), (String(NSEvent.SpecialKey.deleteForward.unicodeScalar), UInt16(117))])
    func restoreWhenSmartDeletingCopiedWord(key: String, keyCode: UInt16) throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        editor.textView.smartInsertDeleteEnabled = true
        
        // select a word as by double-clicking
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.selectionGranularity = .selectByWord
        editor.textView.copySelectionOnSelect()
        
        try editor.typeKey(key, keyCode: keyCode)
        
        #expect(editor.textView.string == "first\ndef\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func restoreWhenTypingOverKeyboardSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        try editor.press(.rightArrow, modifiers: [.control, .shift])
        try editor.press(.rightArrow, modifiers: [.control, .shift])
        try editor.releaseModifiers()
        #expect(editor.pasteboard.string(forType: .string) == "de")
        
        try editor.typeKey("x", keyCode: 7)
        
        #expect(editor.textView.string == "first\nabc xf\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func keepClipboardWhenTypingOverOtherSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.selectedRange = NSRange(location: 10, length: 3)
        
        try editor.typeKey("x", keyCode: 7)
        
        #expect(editor.textView.string == "first\nabc x\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func keepClipboardWhenDeletingLargerSelection() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.selectedRange = NSRange(location: 5, length: 5)
        
        try editor.typeKey("\u{7F}", keyCode: 51)  // Delete
        
        #expect(editor.textView.string == "firstdef\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func keepClipboardWhenChangedWithoutKey() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        
        editor.textView.insertText("x", replacementRange: NSRange(location: 6, length: 3))
        
        #expect(editor.textView.string == "first\nx def\nlast")
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    @Test func keepClipboardWhenTypingWhileDisabled() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        editor.textView.selectedRange = NSRange(location: 6, length: 3)
        editor.textView.copySelectionOnSelect()
        editor.textView.copiesOnSelect = false
        
        try editor.typeKey("x", keyCode: 7)
        
        #expect(editor.pasteboard.string(forType: .string) == "abc")
    }
    
    
    // MARK: Keyboard Selection
    
    @Test func copyKeyboardSelectionOnModifierRelease() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        try editor.press(.rightArrow, modifiers: [.control, .shift])
        try editor.press(.rightArrow, modifiers: [.control, .shift])
        
        #expect(editor.textView.selectedRange == NSRange(location: 10, length: 2))
        #expect(editor.textView.isSelectingForCopy)
        #expect(editor.pasteboard.string(forType: .string) == "previous")
        
        try editor.releaseModifiers()
        
        #expect(!editor.textView.isSelectingForCopy)
        #expect(editor.pasteboard.string(forType: .string) == "de")
        
        #expect(editor.clipboard.restoreBeforePaste(in: editor.textView))
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func keyboardSelectionKeepsOtherModifiers() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        try editor.press(.rightArrow, modifiers: [.control, .option, .shift])
        try editor.releaseModifiers()
        
        #expect(editor.textView.selectedRange == NSRange(location: 10, length: 3))
        #expect(editor.pasteboard.string(forType: .string) == "def")
    }
    
    
    @Test func copyKeyboardSelectionOnResigningFirstResponder() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        try editor.press(.leftArrow, modifiers: [.control, .shift])
        #expect(editor.window.makeFirstResponder(nil))
        
        #expect(!editor.textView.isSelectingForCopy)
        #expect(editor.pasteboard.string(forType: .string) == " ")
    }
    
    
    @Test func controlShiftArrowWhenDisabled() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        editor.textView.copiesOnSelect = false
        
        try editor.press(.rightArrow, modifiers: [.control, .shift])
        try editor.releaseModifiers()
        
        // the standard key binding selects to the end of the line
        #expect(editor.textView.selectedRange == NSRange(location: 10, length: 3))
        #expect(!editor.textView.isSelectingForCopy)
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
    
    
    @Test func shiftArrowDoesNotCopy() throws {
        
        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        
        try editor.press(.rightArrow, modifiers: [.shift])
        try editor.releaseModifiers()
        
        #expect(editor.textView.selectedRange == NSRange(location: 10, length: 1))
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }


    // MARK: Key Equivalents

    @Test func menuUsesControlShiftVerticalArrows() throws {

        let items = try #require(NSApp.mainMenu).items.flatMap { $0.submenu?.items ?? [] }.flatMap { [$0] + ($0.submenu?.items ?? []) }

        for key in [NSEvent.SpecialKey.upArrow, .downArrow] {
            #expect(items.contains { $0.keyEquivalent == String(key.unicodeScalar) && $0.keyEquivalentModifierMask == [.control, .shift] })
        }
    }


    @Test func takeControlShiftVerticalArrowsBeforeMenu() throws {

        let editor = try CopyOnSelectEditor()
        defer { editor.close() }

        #expect(editor.window.performKeyEquivalent(with: try editor.keyEvent(.downArrow, modifiers: [.control, .shift])))
        try editor.releaseModifiers()

        #expect(editor.textView.selectedRange == NSRange(location: 10, length: 8))
        #expect(editor.textView.insertionLocations.isEmpty)
        #expect(editor.pasteboard.string(forType: .string) == "def\nlast")

        #expect(editor.window.performKeyEquivalent(with: try editor.keyEvent(.upArrow, modifiers: [.control, .shift])))
        #expect(editor.window.performKeyEquivalent(with: try editor.keyEvent(.upArrow, modifiers: [.control, .shift])))
        try editor.releaseModifiers()

        #expect(editor.textView.selectedRange == NSRange(location: 4, length: 6))
        #expect(editor.pasteboard.string(forType: .string) == "t\nabc ")
    }


    @Test func leaveControlShiftVerticalArrowsToMenuWhenDisabled() throws {

        let editor = try CopyOnSelectEditor()
        defer { editor.close() }
        editor.textView.copiesOnSelect = false

        #expect(!editor.window.performKeyEquivalent(with: try editor.keyEvent(.downArrow, modifiers: [.control, .shift])))
        #expect(editor.textView.selectedRange == NSRange(location: 10, length: 0))
        #expect(editor.pasteboard.string(forType: .string) == "previous")
    }
}


/// An editor with copy-on-select enabled, a private pasteboard containing "previous", and the cursor before "def".
@MainActor private struct CopyOnSelectEditor {
    
    let window: NSWindow
    let textView: EditorTextView
    let pasteboard: NSPasteboard
    let clipboard: SelectionClipboard
    private let previousKeyBindings: TextKeyBindingMap
    
    
    init() throws {
        
        let textStorage = NSTextStorage(string: "first\nabc def\nlast")
        let scanner = LineEndingScanner(textStorage: textStorage, lineEnding: .lf)
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 400, height: 200), textStorage: textStorage, lineEndingScanner: scanner)
        textView.isEditable = true
        textView.isSelectable = true
        textView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        textView.didChangeText()
        textView.selectedRange = NSRange(location: 10, length: 0)
        
        let pasteboard = NSPasteboard.withUniqueName()
        pasteboard.clearContents()
        pasteboard.setString("previous", forType: .string)
        
        let clipboard = SelectionClipboard(pasteboard: pasteboard)
        textView.selectionClipboard = clipboard
        textView.copiesOnSelect = true
        
        let window = NSWindow(contentRect: textView.frame, styleMask: .titled, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = textView
        try #require(window.makeFirstResponder(textView))
        
        // use the standard key bindings
        self.previousKeyBindings = KeyBindingManager.shared.textKeyBindings
        KeyBindingManager.shared.textKeyBindings = TextKeyBindingMap()
        
        self.window = window
        self.textView = textView
        self.pasteboard = pasteboard
        self.clipboard = clipboard
    }
    
    
    func close() {
        
        KeyBindingManager.shared.textKeyBindings = self.previousKeyBindings
        self.window.close()
        self.pasteboard.releaseGlobally()
    }
    
    
    /// Sends a key-down event of the given navigation key to the text view.
    func press(_ key: NSEvent.SpecialKey, modifiers: NSEvent.ModifierFlags) throws {

        self.textView.keyDown(with: try self.keyEvent(key, modifiers: modifiers))
    }


    /// Creates a key-down event of the given navigation key.
    func keyEvent(_ key: NSEvent.SpecialKey, modifiers: NSEvent.ModifierFlags) throws -> NSEvent {

        let character = String(key.unicodeScalar)
        let keyCode: UInt16 = switch key {
            case .leftArrow: 123
            case .rightArrow: 124
            case .downArrow: 125
            case .upArrow: 126
            default: 0
        }

        return try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers.union([.function, .numericPad]),
                                             timestamp: 0, windowNumber: self.window.windowNumber, context: nil,
                                             characters: character, charactersIgnoringModifiers: character,
                                             isARepeat: false, keyCode: keyCode))
    }
    
    
    /// Sends a key-down event without modifier keys that types the given characters to the text view.
    func typeKey(_ characters: String, keyCode: UInt16) throws {
        
        let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                  timestamp: 0, windowNumber: self.window.windowNumber, context: nil,
                                                  characters: characters, charactersIgnoringModifiers: characters,
                                                  isARepeat: false, keyCode: keyCode))
        
        self.textView.keyDown(with: event)
    }
    
    
    /// Sends a flags-changed event with no modifier keys pressed to the text view.
    func releaseModifiers() throws {
        
        let event = try #require(NSEvent.keyEvent(with: .flagsChanged, location: .zero, modifierFlags: [],
                                                  timestamp: 0, windowNumber: self.window.windowNumber, context: nil,
                                                  characters: "", charactersIgnoringModifiers: "",
                                                  isARepeat: false, keyCode: 59))
        
        self.textView.flagsChanged(with: event)
    }
}
