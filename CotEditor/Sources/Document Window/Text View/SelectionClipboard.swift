//
//  SelectionClipboard.swift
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
import StringUtils

/// Copies selections to the clipboard automatically and remembers what the clipboard held before,
/// so that pasting over an automatically copied selection pastes the previous clipboard contents instead,
/// and typing over or deleting the selection puts the previous contents back on the clipboard.
@MainActor final class SelectionClipboard {
    
    // MARK: Public Properties
    
    static let shared = SelectionClipboard(pasteboard: .general)
    
    let pasteboard: NSPasteboard
    
    
    // MARK: Private Properties
    
    /// The clipboard contents just before the latest automatic copy.
    private var previousContents: PasteboardSnapshot?
    
    /// The pasteboard change count right after the latest automatic copy.
    private var copiedChangeCount: Int?
    
    /// The text view, selected ranges, and selected strings of the latest automatic copy.
    private weak var copiedTextView: NSTextView?
    private var copiedRanges: [NSRange] = []
    private var copiedStrings: [String] = []
    
    
    // MARK: Lifecycle
    
    init(pasteboard: NSPasteboard) {
        
        self.pasteboard = pasteboard
    }
    
    
    // MARK: Public Methods
    
    /// Whether the clipboard still holds the latest automatic copy.
    var holdsAutomaticCopy: Bool {
        
        self.copiedChangeCount == self.pasteboard.changeCount
    }
    
    
    /// Copies the current selection of the given text view to the clipboard.
    ///
    /// The clipboard contents before the copy are kept to be restored by `restoreBeforePaste(in:)`.
    /// Nothing happens if the selection is empty or is the one already copied automatically.
    ///
    /// - Parameter textView: The text view whose selection is copied.
    /// - Returns: `true` if the selection was copied.
    @discardableResult func copySelection(of textView: NSTextView) -> Bool {
        
        let ranges = textView.selectedRanges.map(\.rangeValue)
        
        guard !ranges.allSatisfy(\.isEmpty) else { return false }
        
        let strings = Self.substrings(of: textView, in: ranges)
        
        // keep the previous contents when the same selection is copied again
        guard !self.isCopiedSelection(of: textView, ranges: ranges, strings: strings) else { return false }
        
        let snapshot = PasteboardSnapshot(pasteboard: self.pasteboard)
        
        guard textView.writeSelection(to: self.pasteboard, types: textView.writablePasteboardTypes) else { return false }
        
        self.previousContents = snapshot
        self.copiedChangeCount = self.pasteboard.changeCount
        self.copiedTextView = textView
        self.copiedRanges = ranges
        self.copiedStrings = strings
        
        return true
    }
    
    
    /// Puts the previous clipboard contents back if the text view is about to paste over the selection that was copied automatically.
    ///
    /// The restored contents stay in the clipboard after pasting.
    ///
    /// - Parameter textView: The text view that is about to paste.
    /// - Returns: `true` if the previous contents were restored.
    @discardableResult func restoreBeforePaste(in textView: NSTextView) -> Bool {
        
        guard self.isCopiedSelection(in: textView) else { return false }
        
        return self.restorePreviousContents(in: textView, replacing: textView.selectedRanges.map(\.rangeValue))
    }
    
    
    /// Whether the current selection of the given text view is the one that the clipboard holds as the latest automatic copy.
    ///
    /// - Parameter textView: The text view to check.
    func isCopiedSelection(in textView: NSTextView) -> Bool {
        
        let ranges = textView.selectedRanges.map(\.rangeValue)
        
        return self.isCopiedSelection(of: textView, ranges: ranges, strings: Self.substrings(of: textView, in: ranges))
    }
    
    
    /// Puts the previous clipboard contents back if the given ranges cover the selection that was copied automatically,
    /// such as when the selection is about to be deleted or typed over.
    ///
    /// The ranges may be larger than the copied selection, for example when smart delete also removes adjacent whitespace.
    ///
    /// - Parameters:
    ///   - textView: The text view whose text is about to change.
    ///   - ranges: The ranges about to be replaced.
    /// - Returns: `true` if the previous contents were restored.
    @discardableResult func restorePreviousContents(in textView: NSTextView, replacing ranges: [NSRange]) -> Bool {
        
        guard
            let previousContents,
            !previousContents.isEmpty,
            self.holdsAutomaticCopy,
            self.copiedTextView === textView,
            self.copiedRanges.allSatisfy({ $0.upperBound <= (textView.string as NSString).length }),
            Self.substrings(of: textView, in: self.copiedRanges) == self.copiedStrings,
            self.copiedRanges.allSatisfy({ copiedRange in
                ranges.contains { $0.location <= copiedRange.location && copiedRange.upperBound <= $0.upperBound }
            })
        else { return false }
        
        previousContents.write(to: self.pasteboard)
        self.reset()
        
        return true
    }
    
    
    // MARK: Private Methods
    
    /// Whether the given selection is the one that the clipboard holds as the latest automatic copy.
    private func isCopiedSelection(of textView: NSTextView, ranges: [NSRange], strings: [String]) -> Bool {
        
        self.holdsAutomaticCopy &&
        self.copiedTextView === textView &&
        self.copiedRanges == ranges &&
        self.copiedStrings == strings
    }
    
    
    /// Forgets the latest automatic copy.
    private func reset() {
        
        self.previousContents = nil
        self.copiedChangeCount = nil
        self.copiedTextView = nil
        self.copiedRanges = []
        self.copiedStrings = []
    }
    
    
    /// Returns the substrings of the text view in the given ranges.
    private static func substrings(of textView: NSTextView, in ranges: [NSRange]) -> [String] {
        
        let string = textView.string as NSString
        
        return ranges.map { string.substring(with: $0) }
    }
}


/// A copy of all items in a pasteboard, keeping every type in its original order.
struct PasteboardSnapshot {
    
    private var items: [[(type: NSPasteboard.PasteboardType, data: Data)]]
    
    
    init(pasteboard: NSPasteboard) {
        
        self.items = (pasteboard.pasteboardItems ?? []).map { item in
            item.types.compactMap { type in item.data(forType: type).map { (type: type, data: $0) } }
        }
        .filter { !$0.isEmpty }
    }
    
    
    /// Whether the snapshot has no content.
    var isEmpty: Bool {
        
        self.items.isEmpty
    }
    
    
    /// Replaces the contents of the given pasteboard with the snapshot.
    ///
    /// - Parameter pasteboard: The pasteboard to write to.
    func write(to pasteboard: NSPasteboard) {
        
        let pasteboardItems = self.items.map { entries in
            let item = NSPasteboardItem()
            for entry in entries {
                item.setData(entry.data, forType: entry.type)
            }
            return item
        }
        
        pasteboard.clearContents()
        pasteboard.writeObjects(pasteboardItems)
    }
}
