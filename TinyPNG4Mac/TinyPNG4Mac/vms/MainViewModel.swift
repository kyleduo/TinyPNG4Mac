//
//  MainViewModel.swift
//  TinyPNG4Mac
//
//  Created by kyleduo on 2024/11/17.
//

import SwiftUI
import UniformTypeIdentifiers
import Combine

class MainViewModel: ObservableObject, TPClientCallback {
    @Published var tasks: [TaskInfo] = []
    @Published var monthlyUsedQuota: Int = -1
    @Published var restoreConfirmTask: TaskInfo?
    @Published var settingsNotReadyMessage: String? = nil
    @Published var showQuitWithRunningTasksAlert: Bool = false
    @Published var targetConvertType: ImageType? = nil
    @Published private(set) var convertTypeName: String = ""

    // 缓存计算结果以提高性能
    @Published private(set) var totalOriginSize: UInt64 = 0
    @Published private(set) var totalFinalSize: UInt64 = 0
    @Published private(set) var completedTaskCount: Int = 0
    @Published private(set) var failedTaskCount: Int = 0

    // 使用队列来优化任务更新
    private let taskUpdateQueue = DispatchQueue(label: "taskUpdate", qos: .userInitiated)
    private var needsStatisticsUpdate = false
    private var cancellables = Set<AnyCancellable>()

    init() {
        TPClient.shared.callback = self
        
        monthlyUsedQuota = AppContext.shared.appConfig.currentUsedQuota() ?? -1
        
        let convertingConfig = AppContext.shared.appConfig.convertingConfig
        if let firstElement = convertingConfig.first {
            let imageType = ImageType.fromConfigName(name: firstElement)
            targetConvertType = imageType
        } else {
            targetConvertType = nil
        }
        
        $targetConvertType
            .dropFirst()
            .sink { newValue in
                let type = newValue
                let config: [String]
                if type == nil {
                    config = []
                } else {
                    config = [type!.toConfigName()]
                }
                AppContext.shared.appConfig.saveConvertConfig(config)
            }
            .store(in: &cancellables)
        
        $targetConvertType
            .map {
                if $0 == nil {
                    String(localized: "Keep origin format")
                } else if $0 == .auto {
                    String(localized: "Auto")
                } else {
                    $0!.toDisplayName()
                }
            }
            .assign(to: &$convertTypeName)
    }

    // 优化统计计算
    private func updateStatistics() {
        guard needsStatisticsUpdate else { return }
        needsStatisticsUpdate = false
        
        var newTotalOriginSize: UInt64 = 0
        var newTotalFinalSize: UInt64 = 0
        var newCompletedCount = 0
        var newFailedCount = 0
        
        for task in tasks {
            newTotalOriginSize += task.originSize ?? 0
            
            switch task.status {
            case .completed:
                newCompletedCount += 1
                newTotalFinalSize += task.finalSize ?? 0
            case .failed:
                newFailedCount += 1
            default:
                break
            }
        }
        
        DispatchQueue.main.async {
            self.totalOriginSize = newTotalOriginSize
            self.totalFinalSize = newTotalFinalSize
            self.completedTaskCount = newCompletedCount
            self.failedTaskCount = newFailedCount
        }
    }

    func createTasks(imageURLs: [URL: URL]) {
        if !validateSettingsBeforeStartTask() {
            return
        }

        Task {
            for (url, inputUrl) in imageURLs {
                let originUrl = url

                let exist = tasks.contains(where: { task in
                    task.originUrl == originUrl && !task.status.isFinished()
                })

                if exist {
                    continue
                }

                if !originUrl.fileExists() {
                    let task = TaskInfo(originUrl: originUrl)
                    task.updateError(error: TaskError.from(message: String(localized: "File does not exists")))
                    appendTask(task: task)
                    continue
                }

                let uuid = UUID().uuidString

                let backupUrl = FileUtils.getBackupUrl(id: uuid)
                do {
                    try originUrl.copyFileTo(backupUrl)
                } catch {
                    let task = TaskInfo(originUrl: originUrl)
                    task.updateError(error: TaskError.from(error: error))
                    appendTask(task: task)
                    continue
                }

                let downloadUrl = FileUtils.getDownloadUrl(id: uuid)
                let previewImage = loadImagePreviewUsingCGImageSource(from: originUrl, maxDimension: 200)

                let fileSize: UInt64
                do {
                    fileSize = try originUrl.sizeOfFile()
                } catch {
                    let task = TaskInfo(originUrl: originUrl)
                    task.updateError(error: TaskError.from(error: error))
                    appendTask(task: task)
                    continue
                }

                let outputUrl: URL
                if AppContext.shared.appConfig.isOverwriteMode() {
                    outputUrl = originUrl
                } else if let outputFolderUrl = AppContext.shared.appConfig.outputDirectoryUrl {
                    let relocatedUrl = FileUtils.getRelocatedRelativePath(of: originUrl, fromDir: inputUrl, toDir: outputFolderUrl)
                    outputUrl = relocatedUrl ?? outputFolderUrl.appendingPathComponent(originUrl.lastPathComponent)
                } else {
                    let task = TaskInfo(originUrl: originUrl)
                    task.updateError(error: TaskError.from(error: FileError.noOutput))
                    appendTask(task: task)
                    continue
                }
                
                let types: [ImageType]
                if let convertType = targetConvertType {
                    if convertType == .auto {
                        types = ImageType.allTypes
                    } else {
                        types = [convertType]
                    }
                } else {
                    types = []
                }

                let task = TaskInfo(
                    originUrl: originUrl,
                    backupUrl: backupUrl,
                    downloadUrl: downloadUrl,
                    outputUrl: outputUrl,
                    originSize: fileSize,
                    filePermission: originUrl.posixPermissionsOfFile() ?? 0x644,
                    previewImage: previewImage ?? NSImage(named: "placeholder")!,
                    convertTypes: types
                )

                print("Task created: \(task)")

                appendTask(task: task)

                TPClient.shared.addTask(task: task)
            }
        }
    }

    func retry(_ task: TaskInfo) {
        TPClient.shared.addTask(task: task)
    }

    func restore(_ task: TaskInfo) {
        guard task.status == .completed else {
            return
        }

        restoreConfirmTask = task
    }

    func clearAllTask() {
        TPClient.shared.stopAllTask()
        tasks.removeAll()
    }

    func clearFinishedTask() {
        tasks.removeAll { $0.status.isFinished() }
    }

    func retryAllFailedTask() {
        tasks.filter { $0.status == .failed }
            .forEach { task in
                retry(task)
            }
    }

    func restoreAll() {
        Task {
            for task in tasks {
                doRestore(task: task)
            }
        }
    }

    func restoreConfirmConfirmed() {
        guard let task = restoreConfirmTask else {
            return
        }

        defer { restoreConfirmTask = nil }

        Task {
            doRestore(task: task)
        }
    }

    func cancelAllTask() {
        TPClient.shared.stopAllTask()
    }

    func shouldTerminate() -> Bool {
        return TPClient.shared.runningTasks == 0
    }

    func showRunnningTasksAlert() {
        showQuitWithRunningTasksAlert = true
    }

    /// Validate settings before create tasks.
    /// - Returns true if the settings is valid
    private func validateSettingsBeforeStartTask() -> Bool {
        let config = AppContext.shared.appConfig
        if config.apiKey.isEmpty {
            DispatchQueue.main.async {
                self.settingsNotReadyMessage = String(localized: "Please set the API key first.")
            }
            return false
        }

        if config.isSaveAsMode() {
            if let outputFolderUrl = config.outputDirectoryUrl {
                if !outputFolderUrl.fileExists() {
                    do {
                        try outputFolderUrl.ensureDirectoryExists()
                        return true
                    } catch {
                        DispatchQueue.main.async {
                            self.settingsNotReadyMessage = String(localized: "Failed to create output directory: \(outputFolderUrl.rawPath()), please re-select the output directory.")
                        }
                        return false
                    }
                }

                if !FileUtils.hasReadAndWritePermission(path: outputFolderUrl.rawPath()) {
                    DispatchQueue.main.async {
                        self.settingsNotReadyMessage = String(localized: "No write permission of output folder \(outputFolderUrl.rawPath()), please re-select the output directory.")
                    }
                    return false
                }
            } else {
                DispatchQueue.main.async {
                    self.settingsNotReadyMessage = String(localized: "\"Save As Mode\" is selected. Please config the output directory first.")
                }
                return false
            }
        }

        return true
    }

    private func doRestore(task: TaskInfo) {
        if task.status != .completed {
            return
        }

        if let backupUrl = task.backupUrl {
            do {
                try backupUrl.copyFileTo(task.originUrl, override: true)
                print("restore success")
                DispatchQueue.main.async {
                    task.status = .restored
                    self.notifyTaskChanged(task: task)
                }
            } catch {
                print("restore fail \(error.localizedDescription)")
            }
        } else {
            print("backup not found")
        }
    }

    func restoreConfirmCancel() {
        restoreConfirmTask = nil
    }

    private func appendTask(task: TaskInfo) {
        DispatchQueue.main.async {
            self.tasks.append(task)
            self.needsStatisticsUpdate = true
            self.updateStatistics()
        }
    }

    private func loadImagePreviewUsingCGImageSource(from url: URL, maxDimension: CGFloat) -> NSImage? {
        // Create CGImageSource from the URL
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }

        // Get image properties to calculate aspect ratio
        guard let imageProperties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any],
              let width = imageProperties[kCGImagePropertyPixelWidth] as? CGFloat,
              let height = imageProperties[kCGImagePropertyPixelHeight] as? CGFloat else {
            return nil
        }

        // Calculate aspect ratio
        let aspectRatio = width / height

        // Determine the size for the thumbnail while preserving the aspect ratio
        var thumbnailSize: CGSize
        if width > height {
            thumbnailSize = CGSize(width: maxDimension, height: maxDimension / aspectRatio)
        } else {
            thumbnailSize = CGSize(width: maxDimension * aspectRatio, height: maxDimension)
        }

        // Create options to generate thumbnail
        let options: [CFString: Any] = [
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
        ]

        // Generate the thumbnail image
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) else {
            return nil
        }

        // Create an NSImage from the CGImage
        return NSImage(cgImage: cgImage, size: thumbnailSize)
    }

    func onTaskChanged(task: TaskInfo) {
        print("onTaskStatusChanged, \(task)")

        notifyTaskChanged(task: task)
    }

    func onMonthlyUsedQuotaUpdated(quota: Int) {
        debugPrint("onMonthlyUsedQuotaUpdated \(quota)")
        AppContext.shared.appConfig.saveUsedQuota(quota)
        monthlyUsedQuota = quota
    }

    private func notifyTaskChanged(task: TaskInfo) {
        if let index = tasks.firstIndex(where: { item in item.id == task.id }) {
            tasks[index] = task
            sortTasksInPlace(&tasks)
            needsStatisticsUpdate = true
            updateStatistics()
        }
    }

    private func sortTasksInPlace(_ tasks: inout [TaskInfo]) {
        tasks.sort { $0 < $1 }
    }
}

struct AlertInfo {
    var type: AlertType
    var title: String
    var message: String
}

enum AlertType {
    case restoreConfirm
}
