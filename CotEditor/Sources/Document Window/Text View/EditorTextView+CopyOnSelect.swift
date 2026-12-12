//
//  EditorTextView+CopyOnSelect.swift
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

extension EditorTextView {
    
    /// The modifier keys that make a keyboard selection to be copied automatically.
    static let selectionCopyModifiers: NSEvent.ModifierFlags = [.control, .shift]
    
    /// The navigation keys that select and copy with `selectionCopyModifiers`.
    private static let selectionCopyKeys: [NSEvent.SpecialKey] = [
        .upArrow, .downArrow, .leftArrow, .rightArrow,
        .home, .end, .pageUp, .pageDown,
    ]
    
    
    // MARK: View Methods

    override func performKeyEquivalent(with event: NSEvent) -> Bool {

        // take Control-Shift navigation keys before the menu items using the same shortcuts,
        // such as Select Column Up/Down (^⇧↑/^⇧↓)
        if self.window?.firstResponder === self, self.selectionCopyEvent(for: event) != nil {
            self.keyDown(with: event)
            return true
        }

        return super.performKeyEquivalent(with: event)
    }


    override func flagsChanged(with event: NSEvent) {
        
        super.flagsChanged(with: event)
        
        // copy the keyboard selection when Control or Shift is released
        if self.isSelectingForCopy, !event.modifierFlags.isSuperset(of: Self.selectionCopyModifiers) {
            self.finishSelectingForCopy()
        }
    }
    
    
    override func shouldChangeText(inRanges affectedRanges: [NSValue], replacementStrings: [String]?) -> Bool {
        
        guard super.shouldChangeText(inRanges: affectedRanges, replacementStrings: replacementStrings) else { return false }
        
        // put the previous clipboard contents back when the copied selection is typed over or deleted with a key,
        // as the text was selected to be edited rather than copied
        // -> Menu commands such as Cut and Paste are not key-down events and handle the clipboard on their own.
        // -> The changed ranges can be larger than the selection, such as with smart delete.
        if self.isEditingCopiedSelection {
            self.selectionClipboard.restorePreviousContents(in: self, replacing: affectedRanges.map(\.rangeValue))
        }
        
        return true
    }
    
    
    // MARK: Action Messages
    
    override func paste(_ sender: Any?) {
        
        self.restoreClipboardBeforePaste()
        
        super.paste(sender)
    }
    
    
    override func pasteAsPlainText(_ sender: Any?) {
        
        self.restoreClipboardBeforePaste()
        
        super.pasteAsPlainText(sender)
    }
    
    
    override func pasteAsRichText(_ sender: Any?) {
        
        self.restoreClipboardBeforePaste()
        
        super.pasteAsRichText(sender)
    }
    
    
    // MARK: Internal Methods
    
    /// Copies the current selection to the clipboard if copying on selection is enabled.
    func copySelectionOnSelect() {
        
        guard self.copiesOnSelect else { return }
        
        self.selectionClipboard.copySelection(of: self)
    }
    
    
    /// Copies the selection made with the keyboard and ends the keyboard selection for copying.
    func finishSelectingForCopy() {
        
        self.isSelectingForCopy = false
        self.copySelectionOnSelect()
    }
    
    
    /// Puts the previous clipboard contents back when pasting over the selection that was copied automatically.
    func restoreClipboardBeforePaste() {
        
        self.selectionClipboard.restoreBeforePaste(in: self)
    }
    
    
    /// Returns the event without Control if the given event is a Control-Shift navigation key press to select and copy text.
    ///
    /// The returned event moves the selection the same way as the event with Shift but without Control.
    ///
    /// - Parameter event: The key-down event.
    /// - Returns: The event to perform instead, or `nil` if the event is not for selecting to copy.
    func selectionCopyEvent(for event: NSEvent) -> NSEvent? {
        
        guard
            self.copiesOnSelect,
            event.type == .keyDown,
            event.modifierFlags.isSuperset(of: Self.selectionCopyModifiers),
            let specialKey = event.specialKey,
            Self.selectionCopyKeys.contains(specialKey),
            !self.hasMarkedText()
        else { return nil }
        
        return NSEvent.keyEvent(with: .keyDown,
                                location: event.locationInWindow,
                                modifierFlags: event.modifierFlags.subtracting(.control),
                                timestamp: event.timestamp,
                                windowNumber: event.windowNumber,
                                context: nil,
                                characters: event.characters ?? "",
                                charactersIgnoringModifiers: event.charactersIgnoringModifiers ?? "",
                                isARepeat: event.isARepeat,
                                keyCode: event.keyCode)
    }
}
