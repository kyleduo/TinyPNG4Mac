//
//  ContentView.swift
//  TinyPNG4Mac
//
//  Created by kyleduo on 2024/11/16.
//

import SwiftUI

struct MainContentView: View {
    @EnvironmentObject var appContext: AppContext
    @ObservedObject var vm: MainViewModel
    /// imageUrl : inputUrl
    @State private var dropResult: [URL: URL] = [:]
    @State private var showAlert = false
    @State private var showOpenPanel = false
    @State private var showRestoreAllConfirmAlert = false
    @State private var alertMessage: String? = nil
    @State private var showOutputDirectoryTips: Bool = false
    @State private var outputDirectoryButtonPosition: CGRect = CGRect.zero
    @State private var rootSize: CGSize = CGSize.zero
    @State private var hoverSaveModeButton: Bool = false
    @State private var showAutoConvertTypeTips: Bool = false
    @State private var autoConvertTypeTipsPosition: CGRect = CGRect.zero
    @State private var hoverConvertTypeMenu: Bool = false

    @AppStorage(AppConfig.key_saveMode) var saveMode: String = AppContext.shared.appConfig.saveMode

    var body: some View {
        ZStack {
            DropFileView(dropResult: $dropResult)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(WindowGlassBackground().allowsHitTesting(false))

            VStack(spacing: 0) {
                Text("TinyPNG")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.primary)
                    .frame(height: 28)

                if vm.tasks.isEmpty {
                    EmptyStateView()
                        .frame(idealWidth: 360, maxWidth: .infinity, idealHeight: 360, maxHeight: .infinity)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        .animation(.easeInOut(duration: 0.4), value: vm.tasks.isEmpty)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(vm.tasks.indices, id: \.self) { index in
                                TaskRowView(vm: vm, task: $vm.tasks[index], last: index == vm.tasks.count - 1)
                                    .transition(.asymmetric(
                                        insertion: .scale(scale: 0.8).combined(with: .opacity),
                                        removal: .scale(scale: 0.8).combined(with: .opacity)
                                    ))
                            }
                        }
                        .animation(.easeInOut(duration: 0.3), value: vm.tasks.count)
                    }
                    .frame(maxWidth: appContext.maxSize.width)
                }

                HorizontalDivider()
                    .padding(vertical: 0, horizontal: 12)
                    .padding(.top, 2)

                // Format converting
                HStack(spacing: 2) {
                    Text("Convert Images to:")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.secondary)

                    Menu {
                        Button {
                            vm.targetConvertType = nil
                        } label: {
                            Text("Keep origin format")
                                .font(.system(size: 12))
                        }

                        Divider()

                        Button {
                            vm.targetConvertType = .auto
                        } label: {
                            Text("Auto")
                                .font(.system(size: 12))
                        }

                        Text("Use the smallest format automatically")
                            .font(.system(size: 10))

                        Divider()

                        ForEach(ImageType.allTypes, id: \.self) { type in
                            Button {
                                vm.targetConvertType = type
                            } label: {
                                Text(type.toDisplayName())
                                    .font(.system(size: 12))
                            }
                        }
                    } label: {
                        Text(vm.convertTypeName)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.secondary)
                            .frame(minWidth: 20)
                    }
                    .padding(vertical: 2, horizontal: 4)
                    .background {
                        if hoverConvertTypeMenu {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.primary.opacity(0.08))
                        } else {
                            Color.clear
                        }
                    }
                    .onHover { hover in
                        hoverConvertTypeMenu = hover
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .tint(Color.secondary)
                    .fixedSize(horizontal: true, vertical: false)
                    .appGlass(interactive: true)

                    if vm.targetConvertType == .auto {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.secondary)
                            .background {
                                GeometryReader { proxy in
                                    Color.clear
                                        .onAppear {
                                            autoConvertTypeTipsPosition = proxy.frame(in: .named("root"))
                                        }
                                        .onChange(of: proxy.frame(in: .named("root"))) { newFrame in
                                            autoConvertTypeTipsPosition = newFrame
                                        }
                                }
                            }
                            .onHover { hover in
                                showAutoConvertTypeTips = hover
                            }
                    }

                    Spacer()
                }
                .padding(vertical: 8, horizontal: 12)

                HorizontalDivider()
                    .padding(vertical: 0, horizontal: 12)
                    .padding(.top, 2)

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        StatisticsRow(
                            icon: "doc.text.fill",
                            label: "全部:",
                            value: "\(vm.tasks.count) 任务, \(vm.totalOriginSize.formatBytes())",
                            color: Color.secondary
                        )
                        
                        StatisticsRow(
                            icon: "checkmark.circle.fill",
                            label: "已完成:",
                            value: "\(vm.completedTaskCount) 任务, \(vm.totalFinalSize.formatBytes())",
                            color: Color(nsColor: .systemGreen)
                        )
                        
                        if vm.failedTaskCount > 0 {
                            StatisticsRow(
                                icon: "xmark.circle.fill",
                                label: "失败:",
                                value: "\(vm.failedTaskCount) 任务",
                                color: Color(nsColor: .systemRed)
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 2) {
                        Text("Save Mode:")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.secondary)

                        settingButton(useButtonStyle: false) {
                            Text(LocalizedStringKey(saveMode))
                                .font(.system(size: 12))
                                .foregroundStyle(Color.secondary)
                                .padding(vertical: 2, horizontal: 4)
                                .background {
                                    if hoverSaveModeButton {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.primary.opacity(0.08))
                                    } else {
                                        Color.clear
                                    }
                                }
                                .onHover { hover in
                                    hoverSaveModeButton = hover
                                }
                        }
                        .appGlass(interactive: true)
                    }
                }
                .padding(EdgeInsets(top: 8, leading: 12, bottom: 0, trailing: 12))

                HStack(alignment: .bottom, spacing: 6) {
                    let usedQuota = vm.monthlyUsedQuota >= 0 ? String(vm.monthlyUsedQuota) : "--"
                    Text("Images compressed this month: \(usedQuota)")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if saveMode == AppConfig.saveModeNameSaveAs {
                        Button {
                            if let outputDir = appContext.appConfig.outputDirectoryUrl {
                                if outputDir.fileExists() {
                                    NSWorkspace.shared.open(outputDir)
                                } else {
                                    alertMessage = String(localized: "The output directory does not exist. It will be automatically created after any task is completed.")
                                }
                            } else {
                                vm.settingsNotReadyMessage = String(localized: "Output directory is not set yet, please select it in the settings window.")
                            }
                        } label: {
                            Image(systemName: "folder.circle.fill")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.secondary)
                                .frame(width: 20, height: 20)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .appGlass(interactive: true)
                        .background {
                            GeometryReader { proxy in
                                Color.clear
                                    .onAppear {
                                        outputDirectoryButtonPosition = proxy.frame(in: .named("root"))
                                    }
                                    .onChange(of: proxy.frame(in: .named("root"))) { newFrame in
                                        outputDirectoryButtonPosition = newFrame
                                    }
                            }
                        }
                        .onHover { hover in
                            showOutputDirectoryTips = hover
                        }
                    }

                    menuEntry()
                }.padding(EdgeInsets(top: 6, leading: 12, bottom: 12, trailing: 12))
            }

            DebugView()

            if let outputDir = appContext.appConfig.outputDirectoryUrl, showOutputDirectoryTips {
                TipsView(message: String(localized: "Click to open: ") + "\n\(outputDir.rawPath())", alignCenterOrRight: false, rootSize: $rootSize, anchorViewFrame: $outputDirectoryButtonPosition)
            }

            if showAutoConvertTypeTips {
                TipsView(message: String(localized: "Use the smallest format automatically"), alignCenterOrRight: true, rootSize: $rootSize, anchorViewFrame: $autoConvertTypeTipsPosition)
            }
        }
        .coordinateSpace(name: "root")
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        rootSize = proxy.size
                    }
                    .onChange(of: proxy.size) { newSize in
                        rootSize = newSize
                    }
            }
        }
        .ignoresSafeArea()
        .onChange(of: dropResult) { newValue in
            if !newValue.isEmpty {
                dropResult = [:]
                vm.createTasks(imageURLs: newValue)
            }
        }
        .alert("Confirm to restore the image?",
               isPresented: Binding(
                   get: { vm.restoreConfirmTask != nil },
                   set: { if !$0 { } }
               ),
               actions: {
                   Button("Restore") { vm.restoreConfirmConfirmed() }
                   Button("Cancel", role: .cancel) { vm.restoreConfirmCancel() }
               },
               message: {
                   let path = vm.restoreConfirmTask == nil ? "" : vm.restoreConfirmTask?.originUrl.rawPath() ?? ""
                   Text("The image at \"\(path)\" will be replaced with the origin file.")
                       .font(.system(size: 12))
               }
        )
        .alert("The config is not ready",
               isPresented: Binding(
                   get: { vm.settingsNotReadyMessage != nil },
                   set: { if !$0 { vm.settingsNotReadyMessage = nil } }
               ),
               actions: {
                   settingButton(title: "Open Settings")
                   Button("Cancel", role: .cancel) { }
               },
               message: {
                   if let message = vm.settingsNotReadyMessage {
                       Text(message)
                   }
               }
        )
        .alert("Confirm to restore all the images?",
               isPresented: $showRestoreAllConfirmAlert,
               actions: {
                   Button("Restore") {
                       vm.restoreAll()
                   }
                   Button("Cancel", role: .cancel) { }
               },
               message: {
                   Text("All compressed images will be replaced with the origin file.")
               }
        )
        .alert("Confirm quit?",
               isPresented: $vm.showQuitWithRunningTasksAlert,
               actions: {
                   Button("Quit") {
                       vm.cancelAllTask()
                       NSApplication.shared.terminate(nil)
                   }
                   Button("Cancel", role: .cancel) {}
               },
               message: {
                   Text("There are ongoing tasks. Quitting will cancel them all.")
               })
        .alert(alertMessage ?? "",
               isPresented: Binding(
                   get: { alertMessage != nil },
                   set: { if !$0 { alertMessage = nil } }
               ),
               actions: {
                   Button("OK") { }
               }
        )
    }

    private func settingButton(title: String) -> some View {
        settingButton {
            Text(title)
        }
    }

    private func settingButton(useButtonStyle: Bool = true, @ViewBuilder view: () -> some View) -> some View {
        if #available(macOS 14.0, *) {
            AnyView(
                SettingsLink {
                    view()
                }
                .modifier(PlainButtonStyleModifier(plainButtonStyle: !useButtonStyle))
            )
        } else {
            AnyView(
                Button {
                    if #available(macOS 13.0, *) {
                        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                    } else {
                        NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
                    }
                } label: {
                    view()
                }
                .modifier(PlainButtonStyleModifier(plainButtonStyle: !useButtonStyle))
            )
        }
    }

    private func menuEntry() -> some View {
        Menu {
            Button {
                vm.retryAllFailedTask()
            } label: {
                Text("Retry all failed tasks")
            }
            .disabled(vm.failedTaskCount == 0)

            Divider()

            Button {
                vm.clearAllTask()
            } label: {
                Text("Clear all tasks")
            }
            .disabled(vm.tasks.count == 0)

            Button {
                vm.clearFinishedTask()
            } label: {
                Text("Clear all finished tasks")
            }
            .disabled(vm.tasks.count == 0)

            Divider()

            Button {
                showRestoreAllConfirmAlert = true
            } label: {
                Text("Restore all compressed images")
            }
            .disabled(vm.completedTaskCount == 0)
        } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.system(size: 12, weight: .medium))
                .frame(width: 20, height: 20)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .frame(width: 20, height: 20)
        .tint(Color.secondary)
        .appGlass(interactive: true)
    }

    private func outputDirExist() -> Bool {
        if let outputDir = appContext.appConfig.outputDirectoryUrl {
            return outputDir.fileExists()
        }
        return false
    }
}

struct TipsView: View {
    let message: String
    let alignCenterOrRight: Bool

    @Binding var rootSize: CGSize
    @Binding var anchorViewFrame: CGRect

    @State private var tipsSize: CGSize = CGSize.zero

    var body: some View {
        Text(message)
            .font(.system(size: 12))
            .foregroundStyle(Color("textBody"))
            .lineLimit(2)
            .padding(vertical: 6, horizontal: 12)
            .background {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.black.opacity(0.8))
            }
            .padding(.leading, 12)
            .padding(.trailing, 12)
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear {
                            tipsSize = proxy.size
                        }
                        .onChange(of: proxy.size) { newSize in
                            tipsSize = newSize
                        }
                }
            }
            .position(x: alignCenterOrRight ? anchorViewFrame.origin.x + anchorViewFrame.width / 2 : rootSize.width / 2 + (rootSize.width - tipsSize.width) / 2, y: anchorViewFrame.origin.y - tipsSize.height / 2 - 4)
    }
}

struct KeyValueLabel: View {
    var key: LocalizedStringKey
    var value: LocalizedStringKey

    var body: some View {
        HStack(spacing: 2) {
            Text(key)
                .font(.system(size: 12))
                .foregroundStyle(Color.secondary)

            Text(value)
                .font(.system(size: 12))
                .foregroundStyle(Color.secondary)
        }
    }
}

struct StatisticsRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 12)
            
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.secondary)
            
            Text(value)
                .font(.system(size: 12))
                .foregroundStyle(Color.secondary)
                .lineLimit(1)
        }
        .transition(.opacity.combined(with: .move(edge: .leading)))
        .animation(.easeInOut(duration: 0.2), value: value)
    }
}

struct WindowGlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowGlassView {
        let view = WindowGlassView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }

    func updateNSView(_ view: WindowGlassView, context: Context) {}
}

final class WindowGlassView: NSVisualEffectView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.isOpaque = false
        window?.backgroundColor = .clear
    }
}

extension View {
    @ViewBuilder
    func appGlass(interactive: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            glassEffect(.regular.interactive(interactive), in: RoundedRectangle(cornerRadius: 8))
        } else {
            background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

struct PlainButtonStyleModifier: ViewModifier {
    var plainButtonStyle: Bool

    func body(content: Content) -> some View {
        if plainButtonStyle {
            content.buttonStyle(PlainButtonStyle())
        } else {
            content
        }
    }
}
