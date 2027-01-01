import Foundation
import AppKit
import UniformTypeIdentifiers
import PhotoStyleShared

extension PhotoStyleWebCoordinator {
    func makeCustomFilmMenu(id: String) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        for (title, command) in [("修改名稱", "rename"), ("拷貝副本", "duplicate"), ("", ""), ("刪除", "delete")] {
            if title.isEmpty { menu.addItem(.separator()); continue }
            let item = NSMenuItem(title: PhotoL10n.text(title), action: #selector(performCustomFilmMenu(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = ["id": id, "command": command]
            item.isEnabled = canImport && customFilmStore.film(id: id) != nil
            menu.addItem(item)
        }
        return menu
    }

    func showCustomFilmMenu(_ payload: [String: Any]) {
        guard canImport, let id = payload["id"] as? String, customFilmStore.film(id: id) != nil else { return }
        filmHoverPreview.cancel(clearCache: true)
        makeCustomFilmMenu(id: id).popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    @objc func performCustomFilmMenu(_ item: NSMenuItem) {
        guard canImport, let payload = item.representedObject as? [String: String],
              let id = payload["id"], customFilmStore.film(id: id) != nil else { return }
        switch payload["command"] {
        case "rename": promptToRenameCustomFilm(id: id)
        case "duplicate":
            do {
                let copy = try customFilmStore.duplicate(id: id)
                filmHoverPreview.cancel(clearCache: true)
                applyCustomFilm(copy)
            } catch { sendToast(error.localizedDescription) }
        case "delete": promptToDeleteCustomFilm(["id": id])
        default: break
        }
    }

    func promptToRenameCustomFilm(id: String) {
        guard canImport, let film = customFilmStore.film(id: id),
              let window = webView?.window, window.attachedSheet == nil else { return }
        let alert = NSAlert()
        alert.messageText = PhotoL10n.text("修改名稱")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 26))
        field.stringValue = film.name
        field.placeholderString = PhotoL10n.text("底片名稱")
        alert.accessoryView = field
        alert.addButton(withTitle: PhotoL10n.text("儲存"))
        alert.addButton(withTitle: PhotoL10n.text("取消"))
        alert.window.initialFirstResponder = field
        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn, let self, self.canImport else { return }
            do {
                _ = try self.customFilmStore.rename(id: id, name: field.stringValue)
                self.filmHoverPreview.cancel(clearCache: true)
                self.sendState(includeImages: false)
            } catch { self.sendToast(error.localizedDescription) }
        }
    }

    func promptToSaveCustomFilm(name: String = "") {
        guard sourceImage != nil, canImport, let window = webView?.window, window.attachedSheet == nil else { return }
        let generation = photoGeneration
        let style = selectedStyle
        let recipe = adjustmentStore.adjustment(for: style)
        let sourceID = selectedCustomFilmID
        let sourceFilm = customFilmStore.film(id: sourceID)
        let alert = NSAlert()
        alert.messageText = PhotoL10n.text("儲存自訂底片")
        alert.informativeText = PhotoL10n.text("為目前的調整參數命名，之後即可從底片庫套用。")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 26))
        field.placeholderString = PhotoL10n.text("底片名稱")
        field.stringValue = name.isEmpty ? sourceFilm?.name ?? "" : name
        alert.accessoryView = field
        alert.addButton(withTitle: PhotoL10n.text("儲存"))
        alert.addButton(withTitle: PhotoL10n.text("取消"))
        alert.window.initialFirstResponder = field
        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn, let self, self.canImport,
                  self.photoGeneration == generation, self.selectedStyle == style,
                  self.selectedCustomFilmID == sourceID,
                  self.adjustmentStore.adjustment(for: style) == recipe else { return }
            do {
                let film = try self.customFilmStore.save(name: field.stringValue, baseStyle: style, adjustment: recipe, sourceID: sourceID)
                if self.selectedCustomFilmID == nil { self.customFilmBaseAdjustment = recipe }
                self.filmHoverPreview.cancel(clearCache: true)
                self.selectedCustomFilmID = film.id
                self.recordEditHistory()
                self.persistCurrentPhotoEdits()
                self.sendState(includeImages: false, externalEdit: true)
                self.sendToast("已儲存「\(film.name)」。")
            } catch { self.sendToast(error.localizedDescription) }
        }
    }

    func exportCustomFilm(_ payload: [String: Any]) {
        guard canImport, let id = payload["id"] as? String,
              let film = customFilmStore.film(id: id), let window = webView?.window,
              window.attachedSheet == nil else { return }
        do {
            let data = try customFilmStore.exportData(id: id)
            let panel = NSSavePanel()
            panel.title = PhotoL10n.text("匯出自訂底片")
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue = film.name.components(separatedBy: CharacterSet(charactersIn: "/:\\")).joined(separator: "-") + ".json"
            panel.beginSheetModal(for: window) { [weak self] response in
                guard response == .OK, let url = panel.url else { return }
                do {
                    try data.write(to: url, options: .atomic)
                    self?.sendToast("底片已匯出。")
                } catch { self?.sendToast("底片匯出失敗。") }
            }
        } catch { sendToast(error.localizedDescription) }
    }

    func importCustomFilm() {
        guard canImport, let window = webView?.window, window.attachedSheet == nil else { return }
        let panel = NSOpenPanel()
        panel.title = PhotoL10n.text("匯入自訂底片")
        panel.allowedContentTypes = [.json]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let self, self.canImport, let url = panel.url else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let data = try handle.read(upToCount: 1_048_577) ?? Data()
                let film = try self.customFilmStore.importData(data)
                self.filmHoverPreview.cancel(clearCache: true)
                self.sendState(includeImages: false)
                self.sendToast("已匯入「\(film.name)」。")
            } catch { self.sendToast(PhotoL10n.text(error.localizedDescription)) }
        }
    }

    func promptToDeleteCustomFilm(_ payload: [String: Any]) {
        guard canImport, let id = payload["id"] as? String, let film = customFilmStore.film(id: id),
              let window = webView?.window, window.attachedSheet == nil else { return }
        let alert = NSAlert()
        alert.messageText = PhotoL10n.text("刪除自訂底片「\(film.name)」？")
        alert.informativeText = PhotoL10n.text("刪除後，已套用到照片上的調整會保留。")
        alert.addButton(withTitle: PhotoL10n.text("刪除"))
        alert.addButton(withTitle: PhotoL10n.text("取消"))
        alert.buttons.first?.hasDestructiveAction = true
        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn, let self else { return }
            do { try self.deleteCustomFilm(id: id) }
            catch { self.sendToast(error.localizedDescription) }
        }
    }

    @discardableResult
    func deleteCustomFilm(id: String) throws -> Bool {
        guard canImport, let film = customFilmStore.film(id: id), try customFilmStore.remove(id: id) else { return false }
        filmHoverPreview.cancel(clearCache: true)
        // Detach the recipe identity without changing any photo's working parameters.
        if selectedCustomFilmID == id {
            selectedCustomFilmID = nil
            customFilmBaseAdjustment = nil
            persistCurrentPhotoEdits()
        }
        func detach(_ snapshot: EditSnapshot) -> EditSnapshot {
            var snapshot = snapshot
            if snapshot.customFilmID == id {
                snapshot.customFilmID = nil
                snapshot.customFilmBaseAdjustment = nil
            }
            return snapshot
        }
        editUndoStack = editUndoStack.map(detach)
        editRedoStack = editRedoStack.map(detach)
        lastEditSnapshot = lastEditSnapshot.map(detach)
        sendState(includeImages: false, externalEdit: true)
        sendToast("\(film.name) 已刪除")
        return true
    }

    // The active custom recipe occupies its base style's working slot. Restore
    // that slot before switching, without adding an intermediate history step.
    func restoreCustomFilmBaseAdjustment() {
        guard selectedCustomFilmID != nil else { return }
        let wasRestoring = isRestoringPhotoEdits
        isRestoringPhotoEdits = true
        adjustmentStore.setAdjustment(customFilmBaseAdjustment ?? .default(for: selectedStyle), for: selectedStyle)
        isRestoringPhotoEdits = wasRestoring
        selectedCustomFilmID = nil
        customFilmBaseAdjustment = nil
    }

    func applyCustomFilm(_ film: CustomFilm) {
        guard let base = PhotoStyle(rawValue: film.baseStyle) else { return }
        let nextAdjustment = adjustmentForSelectingCustomFilm(film)
        restoreCustomFilmBaseAdjustment()
        customFilmBaseAdjustment = adjustmentStore.adjustment(for: base)
        selectedStyle = base
        selectedCustomFilmID = film.id
        UserDefaults.standard.set(base.rawValue, forKey: Self.selectedStyleDefaultsKey)
        adjustmentStore.setAdjustment(nextAdjustment, for: base)
        recordEditHistory()
        persistCurrentPhotoEdits()
        applySelectedStyle()
        sendState(includeImages: true, externalEdit: true)
    }

    func adjustmentForSelectingCustomFilm(_ film: CustomFilm) -> StyleAdjustment {
        film.adjustment.preservingPhotoGeometry(from: adjustmentStore.adjustment(for: selectedStyle))
    }

    func sampleWhiteBalance(_ payload: [String: Any]) {
        guard let rgb = payload["rgb"] as? [Double], rgb.count == 3,
              rgb.allSatisfy({ $0.isFinite && $0 >= 0 && $0 <= 1 }), sourceImage != nil,
              !isRenderingPreview, !isLoadingImage, !isComputing, !isSavingImage, !isMCPMutating,
              !isDetectingSubjectMask, !isTerminating,
              payload["photoGeneration"] as? String == photoGeneration.uuidString,
              payload["style"] as? String == selectedStyle.rawValue,
              payload["customFilmID"] as? String == selectedCustomFilmID,
              (payload["previewRevision"] as? NSNumber)?.uint64Value == previewRevision else { return }
        guard !selectedStyle.isMonochrome else { sendToast("請使用彩色照片取樣白平衡。"); return }
        let style = selectedStyle, generation = photoGeneration, customID = selectedCustomFilmID
        let revision = previewRevision
        let adjustment = adjustmentStore.adjustment(for: style)
        guard adjustment.intensity > 0 || adjustment.filmEffects.revised else { sendToast("請先提高風格強度，再取樣白平衡。"); return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = PhotoToneProcessor.neutralBalance(sRGB: rgb,
                warmth: adjustment.whiteBalanceWarmth, tint: adjustment.whiteBalanceTint,
                strength: adjustment.filmEffects.revised ? 1 : adjustment.intensity / 100, revised: adjustment.filmEffects.revised)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.photoGeneration == generation, self.selectedStyle == style,
                      self.selectedCustomFilmID == customID, self.previewRevision == revision,
                      !self.isLoadingImage, !self.isComputing, !self.isSavingImage, !self.isMCPMutating,
                      !self.isDetectingSubjectMask, !self.isTerminating,
                      self.adjustmentStore.adjustment(for: style) == adjustment else { return }
                guard let result else { self.sendToast("此處過暗或已過曝，請改選灰色或白色區域。"); return }
                self.updateAdjustments([
                    ["style": style.rawValue, "key": "whiteBalanceWarmth", "value": result.warmth],
                    ["style": style.rawValue, "key": "whiteBalanceTint", "value": result.tint]
                ])
                if !result.reached { self.sendToast("此處偏色較重，色溫與色偏已調到上限，仍無法完全變成中性灰。") }
                self.sendState(includeImages: true, externalEdit: true)
            }
        }
    }

    func setStyle(_ payload: [String: Any]) {
        if let id = payload["style"] as? String, let film = customFilmStore.film(id: id) {
            applyCustomFilm(film)
            return
        }
        guard let rawValue = payload["style"] as? String,
              let style = PhotoStyle(rawValue: rawValue) else {
            return
        }
        let wasCustom = selectedCustomFilmID != nil
        let hasAvailableAI = aiModelStore.status.ready && !aiModelStore.isBusy
        guard wasCustom || style != selectedStyle || !hasAvailableAI || style == .original else { return }
        let nextAdjustment = adjustmentForSelectingStyle(style)
        restoreCustomFilmBaseAdjustment()
        selectedStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: Self.selectedStyleDefaultsKey)
        adjustmentStore.setAdjustment(nextAdjustment, for: style)
        applySelectedStyle()
        sendState(includeImages: true)
    }

    // Both hover and a committed selection resolve the same recipe without writes.
    func adjustmentForSelectingStyle(_ style: PhotoStyle) -> StyleAdjustment {
        let currentAdjustment = adjustmentStore.adjustment(for: selectedStyle)
        let previous = selectedCustomFilmID != nil && style == selectedStyle
            ? (customFilmBaseAdjustment ?? .default(for: style)) : adjustmentStore.adjustment(for: style)
        let hasAvailableAI = aiModelStore.status.ready && !aiModelStore.isBusy
        if !hasAvailableAI || style == .original {
            return LegacyStyleAdjustmentStore.defaultAdjustment(for: style, previous: previous, preservingCropFrom: currentAdjustment)
        }
        let currentExposure = currentAdjustment.exposure
        var nextAdjustment = previous
        // Keep an existing image-specific AI result when revisiting a style.
        // Styles without an analysis continue to share the photo's base exposure.
        if nextAdjustment.sourceToneZones == nil {
            nextAdjustment.exposure = currentExposure
        }
        nextAdjustment.hdrAmount = currentAdjustment.hdrAmount
        if nextAdjustment.hdrToneCurve == nil {
            nextAdjustment.hdrToneCurve = currentAdjustment.hdrToneCurve
        }
        nextAdjustment.cropAspectRatio = currentAdjustment.cropAspectRatio
        nextAdjustment.cropRotation = currentAdjustment.cropRotation
        nextAdjustment.cropScale = currentAdjustment.cropScale
        nextAdjustment.cropWidth = currentAdjustment.cropWidth
        nextAdjustment.cropHeight = currentAdjustment.cropHeight
        nextAdjustment.cropHorizontalPosition = currentAdjustment.cropHorizontalPosition
        nextAdjustment.cropVerticalPosition = currentAdjustment.cropVerticalPosition
        nextAdjustment.imageScoped = nextAdjustment.imageScoped
            || abs(currentExposure) > 0.001
            || currentAdjustment.hdrToneCurve != nil
            || currentAdjustment.cropAspectRatio != .original
            || currentAdjustment.cropRotation != 0
        return nextAdjustment
    }

    func resetAdjustments(_ payload: [String: Any]) {
        guard sourceImage != nil, !isTerminating, !isLoadingImage, !isComputing,
              !isSavingImage, !isMCPMutating, !isDetectingSubjectMask, !isRepairingImage,
              payload["style"] as? String == selectedStyle.rawValue else { return }
        if let ids = payload["ids"] as? [String], Set(ids).count > 1 {
            guard photoRecipeTask == nil else { return }
            let selected = Set(ids)
            let urls = photoDirectoryStore.items.filter { selected.contains($0.id) }
                .compactMap { photoDirectoryStore.url(for: $0.id) }
            guard !urls.isEmpty else { return }
            photoRecipeTask = Task { @MainActor [weak self] in
                guard let self else { return }
                _ = await self.performPhotoRecipeOperation(.reset, urls: urls)
                self.photoRecipeTask = nil
            }
            return
        }
        if !repairPatches.isEmpty {
            repairPatches.removeAll()
            sourceSubjectMask = nil
            subjectMaskAttemptedGeneration = nil
            photoPreviewCache.removeAllObjects()
        }
        isRestoringPhotoEdits = true
        selectedCustomFilmID = nil
        customFilmBaseAdjustment = nil
        selectedStyle = .original
        UserDefaults.standard.set(selectedStyle.rawValue, forKey: Self.selectedStyleDefaultsKey)
        manualAdjustments = PhotoManualAdjustments(hasCompleteHistory: true)
        adjustmentStore.restorePhotoAdjustments([:])
        isRestoringPhotoEdits = false
        persistCurrentPhotoEdits()
        if let url = sourceFileURL { photoEditStore.clearEdited(at: url) }
        resetEditHistory()
        applySelectedStyle()
        sendState(includeImages: true)
        sendToast("\(customFilmStore.film(id: selectedCustomFilmID)?.name ?? PhotoL10n.text(selectedStyle.title)) 已恢復預設值。")
    }

    func setLanguage(_ payload: [String: Any]) {
        let preference = payload["preference"] as? String ?? payload["language"] as? String ?? "automatic"
        let language = PhotoL10n.resolve(preference)
        UserDefaults.standard.set(preference, forKey: PhotoL10n.preferenceKey)
        promptLanguage = language
        UserDefaults.standard.set(language, forKey: Self.promptLanguageDefaultsKey)
        sendState(includeImages: false)
    }

    func setOriginalResolutionEditing(_ payload: [String: Any]) {
        guard let enabled = boolValue(from: payload["enabled"]),
              enabled != originalResolutionEditing else { return }
        originalResolutionEditing = enabled
        UserDefaults.standard.set(enabled, forKey: Self.originalResolutionEditingDefaultsKey)
        applySelectedStyle()
        sendState(includeImages: true)
    }

    func setShowAllFilms(_ payload: [String: Any]) {
        guard let enabled = boolValue(from: payload["enabled"]), enabled != showAllFilms else { return }
        showAllFilms = enabled
        UserDefaults.standard.set(enabled, forKey: "showAllFilms.v1")
        sendState(includeImages: false)
    }

    func setExposureExpansionEnabled(_ payload: [String: Any]) {
        guard !isSavingImage, let enabled = boolValue(from: payload["enabled"]),
              enabled != exposureExpansionEnabled else { return }
        exposureExpansionEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "exposureExpansionEnabled.v1")
        sendState(includeImages: false)
    }

    func setModernFilmExposureEnabled(_ payload: [String: Any]) {
        guard !isSavingImage, let enabled = boolValue(from: payload["enabled"]),
              enabled != modernFilmExposureEnabled else { return }
        modernFilmExposureEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "modernFilmExposureEnabled.v1")
        photoPreviewCache.removeAllObjects()
        applySelectedStyle()
        sendState(includeImages: true)
    }

    func setHighlightProtectionEnabled(_ payload: [String: Any]) {
        guard !isSavingImage, let enabled = boolValue(from: payload["enabled"]),
              enabled != highlightProtectionEnabled else { return }
        highlightProtectionEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "highlightProtectionEnabled.v1")
        photoPreviewCache.removeAllObjects()
        applySelectedStyle()
        sendState(includeImages: true)
    }

    func setHDRFeatureEnabled(_ payload: [String: Any]) {
        guard let enabled = boolValue(from: payload["enabled"]),
              enabled != hdrFeatureEnabled else {
            return
        }
        hdrFeatureEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.hdrFeatureEnabledDefaultsKey)
        applySelectedStyle()
        sendState(includeImages: true)
    }

    func updateAdjustment(_ payload: [String: Any]) {
        updateAdjustments([payload])
    }

    // Apply a transaction before rendering so MCP batches never publish partial edits.
    func updateAdjustments(_ payloads: [[String: Any]], detectSubjectMask: Bool = true, interactive: Bool = false, userInitiated: Bool = false) {
        guard !payloads.isEmpty else { return }
        let previousHistoryBatch = editHistoryBatchID
        editHistoryBatchID = previousHistoryBatch ?? UUID().uuidString
        defer { editHistoryBatchID = previousHistoryBatch }
        // Film edits have a strict shared contract. Reject a malformed batch before
        // changing any style so a bad enum/value cannot partially apply other edits.
        let filmKeys = Set(["scannerSource", "printRecipe", "paperProfile", "layerResponse", "couplerAmount", "couplerRadius", "interimageAmount", "layerCalibration", "colorRevision", "effectsRevision", "filmSharpness", "filmGrain", "pushProcessing", "shootingExposure", "reciprocityData", "dyeFading", "fadingHumidity", "displayLight", "scanDodging", "scanBalance", "scanSharpness", "filmDust", "filmScratches", "dustPattern", "expiredYears", "flashExposure", "flashColor", "takingLight", "lightLeak", "lightLeakPosition", "lightLeakSpread", "filmWidthMM", "grainDistribution", "grainLayering", "emulsionMTF", "paperScatter", "paperWhite", "paperDensityOffset", "reciprocityAmount", "exposureSeconds", "halationBase", "halationRing", "printToner", "tonerAmount", "baseTint", "baseTintAmount", "silverRetention", "developerTemperature", "developerActivity", "scannerProfile", "scannerIlluminant", "scanExposure", "scanContrast", "scanSaturation", "scanDensityCorrection", "scanFlare", "scanMidtoneWarmth", "scanHighlightWarmth", "printIlluminant", "viewIlluminant", "filmColorModel", "printExposure", "printExposureHighlights", "printExposureMidtones", "printExposureShadows", "deepShadowAmount", "printContrast", "developmentAmount", "developmentTime", "developmentDiffusion", "developmentAgitation", "grainMode", "grainSize", "grainClumping", "grainChroma",
                            "bloomAmount", "bloomRadius", "bloomThreshold",
                            "halationAmount", "halationRadius", "halationThreshold",
                            "monochromeFilter", "monochromeFilterStrength"]).union(PhotoDeveloperSettings.Control.allCases.map(\.rawValue))
        for payload in payloads {
            if payload["key"] as? String == "printRecipe" {
                let style = (payload["style"] as? String).flatMap(PhotoStyle.init(rawValue:)) ?? selectedStyle
                guard PhotoPrintRecipe.supports(style.filmStock) else { return }
            }
            if let key = payload["key"] as? String, filmKeys.contains(key) {
                guard let value = payload["value"],
                      (try? PhotoStyleMCPTools.validate("update_adjustments", arguments: ["changes": [key: value]])) != nil else { return }
            }
        }
        var updates: [PhotoStyle: StyleAdjustment] = [:]
        var needsSubjectMask = false
        // 配方先套用，再套用同批的個別微調，避免字典順序影響結果。
        let orderedPayloads = payloads.filter { $0["key"] as? String == "printRecipe" }
            + payloads.filter { $0["key"] as? String != "printRecipe" }
        for payload in orderedPayloads {
            let style = (payload["style"] as? String).flatMap(PhotoStyle.init(rawValue:)) ?? selectedStyle
            var adjustment = updates[style] ?? adjustmentStore.adjustment(for: style)
            let previous = adjustment

            if let cropValues = payload["cropValues"] as? [String: Any] {
                var hasValidCropValue = false
                if let raw = cropValues["cropAspectRatio"] as? String, let ratio = CropAspectRatio(rawValue: raw) {
                    adjustment.cropAspectRatio = ratio
                    hasValidCropValue = true
                }
                if let value = doubleValue(from: cropValues["cropRotation"]) {
                    adjustment.cropRotation = value
                    hasValidCropValue = true
                }
                if let value = doubleValue(from: cropValues["cropScale"]) {
                    adjustment.cropScale = value
                    hasValidCropValue = true
                }
                if let value = doubleValue(from: cropValues["cropWidth"]) {
                    adjustment.cropWidth = value
                    hasValidCropValue = true
                }
                if let value = doubleValue(from: cropValues["cropHeight"]) {
                    adjustment.cropHeight = value
                    hasValidCropValue = true
                }
                if let value = doubleValue(from: cropValues["cropHorizontalPosition"]) {
                    adjustment.cropHorizontalPosition = value
                    hasValidCropValue = true
                }
                if let value = doubleValue(from: cropValues["cropVerticalPosition"]) {
                    adjustment.cropVerticalPosition = value
                    hasValidCropValue = true
                }
                if hasValidCropValue { adjustment.imageScoped = true }
            } else if let key = payload["key"] as? String {
                let value = payload["value"]
                if let control = PhotoDeveloperSettings.Control(rawValue: key), let number = doubleValue(from: value) {
                    guard style.filmStock != nil || style == .original else { continue }
                    adjustment.filmEffects.developerChemistry[control] = number
                } else if updateSourceToneAdjustment(&adjustment, key: key, value: value) {
                    adjustment.imageScoped = true
                } else {
                    switch key {
                case "intensity":
                    adjustment.intensity = doubleValue(from: value) ?? adjustment.intensity
                case "exposure":
                    adjustment.exposure = doubleValue(from: value) ?? adjustment.exposure
                case "vibrance":
                    adjustment.vibrance = doubleValue(from: value) ?? adjustment.vibrance
                case "saturation":
                    adjustment.saturation = doubleValue(from: value) ?? adjustment.saturation
                case "whiteBalanceWarmth":
                    adjustment.whiteBalanceWarmth = doubleValue(from: value) ?? adjustment.whiteBalanceWarmth
                case "whiteBalanceTint":
                    adjustment.whiteBalanceTint = doubleValue(from: value) ?? adjustment.whiteBalanceTint
                case "brightness":
                    adjustment.brightness = doubleValue(from: value) ?? adjustment.brightness
                case "contrast":
                    adjustment.contrast = doubleValue(from: value) ?? adjustment.contrast
                case "grain":
                    adjustment.grain = doubleValue(from: value) ?? adjustment.grain
                case "grainMode":
                    if let rawValue = value as? String, let mode = PhotoFilmEffects.GrainMode(rawValue: rawValue) { adjustment.filmEffects.grainMode = mode }
                case "filmColorModel":
                    if let rawValue = value as? String, let model = PhotoFilmEffects.ColorModel(rawValue: rawValue) { adjustment.filmEffects.colorModel = model }
                case "printIlluminant": adjustment.filmEffects.printIlluminant = PhotoFilmEffects.Illuminant(rawValue: value as! String)!
                case "viewIlluminant": adjustment.filmEffects.viewIlluminant = PhotoFilmEffects.Illuminant(rawValue: value as! String)!
                case "scannerSource":
                    adjustment.filmEffects.scannerSource = PhotoFilmEffects.ScannerSource(rawValue: value as! String)!
                    if adjustment.filmEffects.scannerSource == .paper, style.filmStock?.isTransparency == true { adjustment.filmEffects.paperProfile = .ilfochrome }
                case "scannerProfile": adjustment.filmEffects.scannerProfile = PhotoFilmEffects.ScannerProfile(rawValue: value as! String)!
                case "scannerIlluminant": adjustment.filmEffects.scannerIlluminant = PhotoFilmEffects.Illuminant(rawValue: value as! String)!
                case "scanExposure": adjustment.filmEffects.scanExposure = doubleValue(from: value)!
                case "scanContrast": adjustment.filmEffects.scanContrast = doubleValue(from: value)!
                case "scanSaturation": adjustment.filmEffects.scanSaturation = doubleValue(from: value)!
                case "scanDensityCorrection": adjustment.filmEffects.scanDensityCorrection = doubleValue(from: value)!
                case "scanFlare": adjustment.filmEffects.scanFlare = doubleValue(from: value)!
                case "scanMidtoneWarmth": adjustment.filmEffects.scanMidtoneWarmth = doubleValue(from: value)!
                case "scanHighlightWarmth": adjustment.filmEffects.scanHighlightWarmth = doubleValue(from: value)!
                case "printExposure":
                    adjustment.filmEffects.setLinkedPrintExposure(doubleValue(from: value)!)
                case "printExposureHighlights": adjustment.filmEffects.printExposureHighlights = doubleValue(from: value)!
                case "printExposureMidtones": adjustment.filmEffects.printExposureMidtones = doubleValue(from: value)!
                case "printExposureShadows": adjustment.filmEffects.printExposureShadows = doubleValue(from: value)!

                case "printContrast": adjustment.filmEffects.printContrast = doubleValue(from: value)!
                case "developmentAmount": adjustment.filmEffects.developmentAmount = doubleValue(from: value)!
                case "developmentTime": adjustment.filmEffects.developmentTime = doubleValue(from: value)!
                case "developmentDiffusion": adjustment.filmEffects.developmentDiffusion = doubleValue(from: value)!
                case "printRecipe":
                    let recipe = PhotoPrintRecipe(rawValue: value as! String)!
                    adjustment.filmEffects = recipe.applying(to: adjustment.filmEffects, stock: style.filmStock)
                case "paperProfile": adjustment.filmEffects.paperProfile = PhotoFilmEffects.PaperProfile(rawValue: value as! String)!
                case "layerResponse": adjustment.filmEffects.layerResponse = doubleValue(from: value)!
                case "couplerAmount": adjustment.filmEffects.couplerAmount = doubleValue(from: value)!
                case "couplerRadius": adjustment.filmEffects.couplerRadius = doubleValue(from: value)!
                case "interimageAmount": adjustment.filmEffects.interimageAmount = doubleValue(from: value)!
                case "layerCalibration": adjustment.filmEffects.layerCalibration = doubleValue(from: value)!
                case "colorRevision": adjustment.filmEffects.colorRevision = doubleValue(from: value)!
                case "effectsRevision": adjustment.filmEffects.effectsRevision = doubleValue(from: value)!
                case "filmSharpness": adjustment.filmEffects.filmSharpness = doubleValue(from: value)!
                case "filmGrain": adjustment.filmEffects.filmGrain = doubleValue(from: value)!
                case "pushProcessing": adjustment.filmEffects.pushProcessing = doubleValue(from: value)!
                case "shootingExposure": adjustment.filmEffects.shootingExposure = doubleValue(from: value)!
                case "reciprocityData": adjustment.filmEffects.reciprocityData = doubleValue(from: value)!
                case "dyeFading": adjustment.filmEffects.dyeFading = doubleValue(from: value)!
                case "fadingHumidity": adjustment.filmEffects.fadingHumidity = doubleValue(from: value)!
                case "displayLight": adjustment.filmEffects.displayLight = doubleValue(from: value)!
                case "scanDodging": adjustment.filmEffects.scanDodging = doubleValue(from: value)!
                case "scanBalance": adjustment.filmEffects.scanBalance = doubleValue(from: value)!
                case "scanSharpness": adjustment.filmEffects.scanSharpness = doubleValue(from: value)!
                case "filmDust": adjustment.filmEffects.filmDust = doubleValue(from: value)!
                case "filmScratches": adjustment.filmEffects.filmScratches = doubleValue(from: value)!
                case "dustPattern": adjustment.filmEffects.dustPattern = doubleValue(from: value)!
                case "expiredYears": adjustment.filmEffects.expiredYears = doubleValue(from: value)!
                case "flashExposure": adjustment.filmEffects.flashExposure = doubleValue(from: value)!
                case "flashColor": adjustment.filmEffects.flashColor = doubleValue(from: value)!
                case "takingLight": adjustment.filmEffects.takingLight = doubleValue(from: value)!
                case "lightLeak": adjustment.filmEffects.lightLeak = doubleValue(from: value)!
                case "lightLeakPosition": adjustment.filmEffects.lightLeakPosition = doubleValue(from: value)!
                case "lightLeakSpread": adjustment.filmEffects.lightLeakSpread = doubleValue(from: value)!
                case "filmWidthMM": adjustment.filmEffects.filmWidthMM = doubleValue(from: value)!
                case "grainDistribution": adjustment.filmEffects.grainDistribution = doubleValue(from: value)!
                case "grainLayering": adjustment.filmEffects.grainLayering = doubleValue(from: value)!
                case "emulsionMTF": adjustment.filmEffects.emulsionMTF = doubleValue(from: value)!
                case "paperScatter": adjustment.filmEffects.paperScatter = doubleValue(from: value)!
                case "paperWhite": adjustment.filmEffects.paperWhite = doubleValue(from: value)!
                case "paperDensityOffset": adjustment.filmEffects.paperDensityOffset = doubleValue(from: value)!
                case "reciprocityAmount": adjustment.filmEffects.reciprocityAmount = doubleValue(from: value)!
                case "exposureSeconds": adjustment.filmEffects.exposureSeconds = doubleValue(from: value)!
                case "halationBase": adjustment.filmEffects.halationBase = doubleValue(from: value)!
                case "halationRing": adjustment.filmEffects.halationRing = doubleValue(from: value)!
                case "printToner":
                    if let rawValue = value as? String, let toner = PhotoFilmEffects.PrintToner(rawValue: rawValue) { adjustment.filmEffects.printToner = toner }
                case "tonerAmount": adjustment.filmEffects.tonerAmount = doubleValue(from: value)!
                case "baseTint":
                    if let rawValue = value as? String, let tint = PhotoFilmEffects.BaseTint(rawValue: rawValue) { adjustment.filmEffects.baseTint = tint }
                case "baseTintAmount": adjustment.filmEffects.baseTintAmount = doubleValue(from: value)!
                case "silverRetention": adjustment.filmEffects.silverRetention = doubleValue(from: value)!
                case "developerTemperature": adjustment.filmEffects.developerTemperature = doubleValue(from: value)!
                case "developerActivity": adjustment.filmEffects.developerActivity = doubleValue(from: value)!
                case "developmentAgitation": adjustment.filmEffects.developmentAgitation = doubleValue(from: value)!
                case "monochromeFilter":
                    if let rawValue = value as? String, let filter = PhotoFilmEffects.MonochromeFilter(rawValue: rawValue) { adjustment.filmEffects.monochromeFilter = filter }
                case "grainSize": adjustment.filmEffects.grainSize = doubleValue(from: value)!
                case "grainClumping": adjustment.filmEffects.grainClumping = doubleValue(from: value)!
                case "grainChroma": adjustment.filmEffects.grainChroma = doubleValue(from: value)!
                case "bloomAmount": adjustment.filmEffects.bloomAmount = doubleValue(from: value)!
                case "bloomRadius": adjustment.filmEffects.bloomRadius = doubleValue(from: value)!
                case "bloomThreshold": adjustment.filmEffects.bloomThreshold = doubleValue(from: value)!
                case "halationAmount": adjustment.filmEffects.halationAmount = doubleValue(from: value)!
                case "halationRadius": adjustment.filmEffects.halationRadius = doubleValue(from: value)!
                case "halationThreshold": adjustment.filmEffects.halationThreshold = doubleValue(from: value)!
                case "monochromeFilterStrength": adjustment.filmEffects.monochromeFilterStrength = doubleValue(from: value)!
                case "vignette":
                    adjustment.vignette = doubleValue(from: value) ?? adjustment.vignette
                case "denoise":
                    adjustment.denoise = doubleValue(from: value) ?? adjustment.denoise
                case "devignette":
                    adjustment.devignette = doubleValue(from: value) ?? adjustment.devignette
                case "vignetteBalance":
                    guard let rawBalance = doubleValue(from: value) else { continue }
                    let balance: Double = min(max(rawBalance, -100.0), 100.0)
                    adjustment.vignette = max(balance, 0.0)
                    adjustment.devignette = max(-balance, 0.0)
                case "backgroundBlur":
                    adjustment.backgroundBlur = doubleValue(from: value) ?? adjustment.backgroundBlur
                case "skinWarmth":
                    adjustment.skinWarmth = doubleValue(from: value) ?? adjustment.skinWarmth
                case "skinWhitening":
                    adjustment.skinWhitening = doubleValue(from: value) ?? adjustment.skinWhitening
                case "skinSmoothing":
                    adjustment.skinSmoothing = doubleValue(from: value) ?? adjustment.skinSmoothing
                case "hdrAmount":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.hdrAmount = number
                    if number > 0, adjustment.hdrToneCurve?.hasVisibleEffect != true {
                        adjustment.hdrToneCurve = PhotoHDRProcessor.manualCurve
                    }
                case "cropAspectRatio":
                    if let value = value as? String,
                       let cropAspectRatio = CropAspectRatio(rawValue: value) {
                        adjustment.cropAspectRatio = cropAspectRatio
                        adjustment.imageScoped = true
                    }
                case "cropRotation":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.cropRotation = number
                    adjustment.imageScoped = true
                case "cropScale":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.cropScale = number
                    adjustment.imageScoped = true
                case "cropWidth":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.cropWidth = number
                    adjustment.imageScoped = true
                case "cropHeight":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.cropHeight = number
                    adjustment.imageScoped = true
                case "cropHorizontalPosition":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.cropHorizontalPosition = number
                    adjustment.imageScoped = true
                case "cropVerticalPosition":
                    guard let number = doubleValue(from: value) else { continue }
                    adjustment.cropVerticalPosition = number
                    adjustment.imageScoped = true
                case "highlightExposure":
                    adjustment.highlightExposure = doubleValue(from: value) ?? adjustment.highlightExposure
                case "highlightIntensity":
                    adjustment.highlightIntensity = doubleValue(from: value) ?? adjustment.highlightIntensity
                case "highlightWarmth":
                    adjustment.highlightWarmth = doubleValue(from: value) ?? adjustment.highlightWarmth
                case "highlightGrain":
                    adjustment.highlightGrain = doubleValue(from: value) ?? adjustment.highlightGrain
                case "midtoneExposure":
                    adjustment.midtoneExposure = doubleValue(from: value) ?? adjustment.midtoneExposure
                case "midtoneIntensity":
                    adjustment.midtoneIntensity = doubleValue(from: value) ?? adjustment.midtoneIntensity
                case "midtoneWarmth":
                    adjustment.midtoneWarmth = doubleValue(from: value) ?? adjustment.midtoneWarmth
                case "midtoneGrain":
                    adjustment.midtoneGrain = doubleValue(from: value) ?? adjustment.midtoneGrain
                case "shadowExposure":
                    adjustment.shadowExposure = doubleValue(from: value) ?? adjustment.shadowExposure
                case "shadowIntensity":
                    adjustment.shadowIntensity = doubleValue(from: value) ?? adjustment.shadowIntensity
                case "shadowWarmth":
                    adjustment.shadowWarmth = doubleValue(from: value) ?? adjustment.shadowWarmth
                case "shadowGrain":
                    adjustment.shadowGrain = doubleValue(from: value) ?? adjustment.shadowGrain
                case "frameEnabled":
                    adjustment.frameEnabled = boolValue(from: value) ?? adjustment.frameEnabled
                case "dateEnabled":
                    adjustment.dateEnabled = boolValue(from: value) ?? adjustment.dateEnabled
                case "frameStyle":
                    if let value = value as? String {
                        adjustment.frameStyle = FrameStyle(rawValue: value) ?? adjustment.frameStyle
                    }
                case "dateStyle":
                    if let value = value as? String {
                        adjustment.dateStyle = DateStampStyle(rawValue: value) ?? adjustment.dateStyle
                    }
                case "dateSource":
                    if let value = value as? String {
                        adjustment.dateSource = DateStampSource(rawValue: value) ?? adjustment.dateSource
                    }
                default:
                    break
                    }
                }
            }

            if adjustment != previous {
                updates[style] = adjustment
                if style == selectedStyle {
                    needsSubjectMask = needsSubjectMask
                        || (adjustment.backgroundBlur > 0 && adjustment.backgroundBlur != previous.backgroundBlur)
                        || (abs(adjustment.skinWarmth) > 0 && adjustment.skinWarmth != previous.skinWarmth)
                        || (adjustment.skinWhitening > 0 && adjustment.skinWhitening != previous.skinWhitening)
                        || (adjustment.skinSmoothing > 0 && adjustment.skinSmoothing != previous.skinSmoothing)
                }
            }
        }
        // Mark explicit UI edits, including a deliberate neutral value. Recipe,
        // AI and MCP changes are not evidence of a manual slider edit.
        let previousManualAdjustments = manualAdjustments
        if userInitiated, sourceImage != nil {
            for payload in orderedPayloads {
                let style = (payload["style"] as? String).flatMap(PhotoStyle.init(rawValue:)) ?? selectedStyle
                if style == selectedStyle, let key = payload["key"] as? String,
                   PhotoManualAdjustments.trackedPrintControls.contains(key) {
                    manualAdjustments.printControls.insert(key)
                }
            }
        }
        let markersChanged = manualAdjustments != previousManualAdjustments
        guard !updates.isEmpty || markersChanged else { return }
        if updates.isEmpty {
            recordEditHistory()
            persistCurrentPhotoEdits()
        }
        for (style, adjustment) in updates {
            adjustmentStore.setAdjustment(adjustment, for: style)
        }
        if updates[selectedStyle] != nil {
            applySelectedStyle(detectSubjectMask: detectSubjectMask && needsSubjectMask, interactive: interactive,
                cropPreview: payloads.contains { $0["cropValues"] != nil || ($0["key"] as? String)?.hasPrefix("crop") == true })
        }
        sendState(includeImages: true)
    }

    private func updateSourceToneAdjustment(
        _ adjustment: inout StyleAdjustment,
        key: String,
        value: Any?
    ) -> Bool {
        let region: String
        let field: String
        if key.hasPrefix("highlightPlan") {
            region = "highlights"
            field = String(key.dropFirst("highlightPlan".count))
        } else if key.hasPrefix("midtonePlan") {
            region = "midtones"
            field = String(key.dropFirst("midtonePlan".count))
        } else if key.hasPrefix("shadowPlan") {
            region = "shadows"
            field = String(key.dropFirst("shadowPlan".count))
        } else {
            return false
        }

        guard ["BaseTone", "Contrast", "Softness", "Highlights", "Shadows", "Fade", "Tint"].contains(field),
              let rawValue = doubleValue(from: value) else { return false }
        var toneZones = adjustment.sourceToneZones ?? emptyToneZones()

        func update(_ toneAdjustment: inout PhotoStylePlan.ToneAdjustment) {
            let signedValue = Int(rawValue.rounded().clamped(to: -100...100))
            let unsignedValue = Int(rawValue.rounded().clamped(to: 0...100))
            switch field {
            case "BaseTone":
                toneAdjustment.baseTone = signedValue
            case "Contrast":
                toneAdjustment.contrast = signedValue
            case "Softness":
                toneAdjustment.softness = unsignedValue
            case "Highlights":
                toneAdjustment.highlights = signedValue
            case "Shadows":
                toneAdjustment.shadows = signedValue
            case "Fade":
                toneAdjustment.fade = unsignedValue
            case "Tint":
                toneAdjustment.tint = signedValue
            default:
                break
            }
        }

        switch region {
        case "highlights":
            update(&toneZones.highlights)
        case "midtones":
            update(&toneZones.midtones)
        default:
            update(&toneZones.shadows)
        }
        adjustment.sourceToneZones = toneZones
        return true
    }

    private func emptyToneZones() -> PhotoStylePlan.ToneZones {
        let empty = PhotoStylePlan.ToneAdjustment(
            baseTone: 0,
            exposure: 0,
            contrast: 0,
            softness: 0,
            grain: 0,
            highlights: 0,
            shadows: 0,
            fade: 0,
            warmth: 0,
            tint: 0
        )
        return PhotoStylePlan.ToneZones(
            shadows: empty,
            midtones: empty,
            highlights: empty
        )
    }

    func updateStylePrompt(_ payload: [String: Any]) {
        guard let rawValue = payload["style"] as? String,
              let style = PhotoStyle(rawValue: rawValue),
              let prompt = payload["prompt"] as? String else {
            return
        }
        let language = StylePromptStore.normalizedLanguage(payload["language"] as? String)
        stylePromptStore.setPrompt(prompt, for: style, language: language)
        sendState(includeImages: false)
        sendToast("Prompt 已更新。")
    }

    func resetStylePrompt(_ payload: [String: Any]) {
        guard let rawValue = payload["style"] as? String,
              let style = PhotoStyle(rawValue: rawValue) else {
            return
        }
        let language = StylePromptStore.normalizedLanguage(payload["language"] as? String)
        stylePromptStore.resetPrompt(for: style, language: language)
        sendState(includeImages: false)
        sendToast("Prompt 已還原。")
    }
}


extension PhotoStyleWebCoordinator {
    func openColorCalibrationPicker() {
        guard sourceImage != nil else { sendToast("請先選取照片。"); return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]; panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false; panel.message = PhotoL10n.text("匯入目前照片／風格的線性色彩校準 JSON")
        // Snapshot the intended photo/style across the asynchronous picker.
        let photo = currentPhotoEditKey, style = selectedStyle
        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url, let self else { return }
            guard !self.isTerminating, !self.isComputing, !self.isLoadingImage, !self.isSavingImage,
                  !self.isMCPMutating, self.currentPhotoEditKey == photo, self.selectedStyle == style else { return }
            do { try self.importColorCalibration(from: url) }
            catch { self.sendToast(error.localizedDescription) }
        }
    }
    func importColorCalibration(from url: URL) throws {
        guard sourceImage != nil else { throw PhotoStyleMCPTools.failure("請先選取照片。") }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size > 0, size <= 65536 else { throw PhotoStyleMCPTools.failure("校準檔不得超過 64 KB。") }
        let data = try Data(contentsOf: url)
        guard data.count <= 65536 else { throw PhotoStyleMCPTools.failure("校準檔不得超過 64 KB。") }
        let calibration = try JSONDecoder().decode(PhotoColorCalibration.self, from: data)
        setColorCalibration(calibration)
    }
    func setColorCalibration(_ calibration: PhotoColorCalibration?) {
        guard sourceImage != nil else { return }
        var adjustment = adjustmentStore.adjustment(for: selectedStyle)
        adjustment.colorCalibration = calibration
        adjustment.imageScoped = true
        adjustmentStore.setAdjustment(adjustment, for: selectedStyle)
        applySelectedStyle(detectSubjectMask: false)
        sendState(includeImages: false)
    }
}
