import AppKit
import SwiftUI
import ServiceManagement

// Use the property wrapper when building with standalone Command Line Tools.
typealias ViewState<Value> = SwiftUI.State<Value>

struct AboutView: View {
    @ObservedObject private var language = LanguageStore.shared
    let icon: NSImage
    let showLicenses: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 5) {
                Image(nsImage: icon)
                    .resizable().interpolation(.high).scaledToFit()
                    .frame(width: 80, height: 80).accessibilityHidden(true)
                Text("DeskNest").font(.system(size: 21, weight: .bold, design: .rounded))
                if let info = Bundle.main.infoDictionary,
                   let version = AboutInfo.versionLabel(in: info, language: language.choice) {
                    Text(version).foregroundStyle(.secondary)
                }
            }
            Text(tr("A little company for your Mac.", "為你的 Mac 添一點陪伴。"))
                .font(.system(size: 14)).italic()
            VStack(spacing: 8) {
                Text("© 2026 Wen-Wei Liao").font(.callout).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    Link("GitHub", destination: AboutInfo.projectURL)
                    Text("·").foregroundStyle(.secondary).accessibilityHidden(true)
                    Button(tr("Licenses", "授權資訊"), action: showLicenses).buttonStyle(.link)
                }
            }
        }
        .frame(width: 316)
        .padding(.bottom, 24)
    }
}

struct LicensesView: View {
    @ObservedObject private var language = LanguageStore.shared
    @ViewState private var selected = DeskNestLicense.code
    private let documents = DeskNestLicense.allCases.reduce(into: [DeskNestLicense: String]()) { texts, license in
        texts[license] = license.text()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker(tr("License scope", "授權範圍"), selection: $selected) {
                ForEach(DeskNestLicense.allCases, id: \.self) { license in
                    Text(license.scope).tag(license)
                }
            }
            .labelsHidden().pickerStyle(.segmented)
            Text(selected.name).font(.headline)
            ScrollView {
                Text(verbatim: documents[selected] ?? tr("Unable to load this license.", "無法讀取這份授權文件。"))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
            }
            .id(selected)
            .frame(width: 530, height: 340)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(20)
    }
}

struct LanguageSelector: View {
    @ObservedObject private var language = LanguageStore.shared
    var body: some View {
        Picker("English / 正體中文", selection: $language.choice) {
            ForEach(Language.allCases, id: \.self) { language in
                Text(language.rawValue).tag(language)
            }
        }
        .labelsHidden().pickerStyle(.segmented).frame(width: 178)
    }
}

struct ChoiceView: View {
    @ObservedObject private var language = LanguageStore.shared
    let pets: [Pet]
    let books: [Pet: SpriteBook]
    let firstRun: Bool
    let apply: (Pet) -> Void
    let dismiss: () -> Void
    @ViewState var selection: Pet
    @Environment(\.colorScheme) private var appearance
    private let accent = Color(red: 0.04, green: 0.48, blue: 0.43)

    private func card(_ pet: Pet) -> some View {
        let picked = selection == pet
        let color: Color
        switch pet.tint {
        case .indigo: color = .indigo
        case .green: color = .green
        case .purple: color = .purple
        case .orange: color = .orange
        case .blue: color = .blue
        case .pink: color = .pink
        case .teal: color = .teal
        }
        let dark = appearance == .dark
        return Button {
            selection = pet
        } label: {
            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    ZStack(alignment: .bottom) {
                        LinearGradient(colors: [color.opacity(dark ? 0.25 : 0.14), color.opacity(dark ? 0.08 : 0.04)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                        Ellipse().fill(.black.opacity(dark ? 0.24 : 0.09)).frame(width: 68, height: 8)
                            .offset(x: pet.cardOffset)
                            .padding(.bottom, 15)
                        if let pose = books[pet]?[.neutral] {
                            Canvas { context, size in
                                let body = CGRect(x: (size.width - 144) / 2, y: 0, width: 144, height: 156)
                                context.withCGContext { c in
                                    c.translateBy(x: 0, y: size.height)
                                    c.scaleBy(x: 1, y: -1)
                                    c.interpolationQuality = .high
                                    pose.draw(in: body, on: c)
                                }
                            }
                            .frame(height: 156).padding(.bottom, 12)
                            .offset(x: pet.cardOffset)
                        }
                    }
                    .frame(height: 180)
                    Image(systemName: picked ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 21, weight: .medium))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(picked ? Color.white : Color.secondary.opacity(0.6), accent)
                        .padding(13)
                }
                Text(pet.name)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .frame(maxWidth: .infinity).frame(height: 45)
                    .background(Color(nsColor: .controlBackgroundColor))
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(picked ? accent : Color.secondary.opacity(0.24), lineWidth: picked ? 2.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(pet.name)
        .accessibilityValue(picked ? tr("Selected", "已選取") : tr("Not selected", "未選取"))
        .accessibilityAddTraits(picked ? .isSelected : [])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(tr("Choose your pet", "選擇桌面夥伴"))
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                Spacer()
                LanguageSelector()
            }
            Text(tr("One pet at a time. Switch anytime from the menu bar.", "選一隻陪你工作，隨時都能從選單列切換。"))
                .foregroundStyle(.secondary).padding(.top, -6)
            if pets.count <= 3 {
                HStack(spacing: 14) {
                    ForEach(pets) { pet in card(pet) }
                }
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(spacing: 14) {
                            ForEach(pets) { pet in card(pet).frame(width: 206).id(pet.id) }
                        }
                        .padding(.bottom, 12)
                    }
                    .onAppear { proxy.scrollTo(selection.id, anchor: .center) }
                }
                .frame(height: 237)
            }
            HStack {
                Label(firstRun ? tr("Drag the nest to move it", "拖曳小窩即可移動") : tr("Each pet keeps its settings", "各自保留偏好設定"), systemImage: firstRun ? "house" : "slider.horizontal.3")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button(firstRun ? tr("Quit", "結束") : tr("Cancel", "取消"), action: dismiss)
                    .keyboardShortcut(.cancelAction)
                Button(firstRun ? tr("Start DeskNest", "開始使用") : tr("Apply", "套用")) {
                    apply(selection)
                }.keyboardShortcut(.defaultAction)
            }.controlSize(.large)
        }
        .padding(24).frame(width: 696)
        .tint(accent)
    }
}

struct SettingsView: View {
    @ObservedObject private var language = LanguageStore.shared
    let reset: () -> Void
    let setDelay: (Double) -> Void
    @ViewState var seconds: Double
    @ViewState private var login = SMAppService.mainApp.status
    @ViewState private var error: String?
    @ViewState private var confirming = false

    private func updateLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            self.error = error.localizedDescription
        }
        login = SMAppService.mainApp.status
    }

    var body: some View {
        Form {
            Section {
                HStack { Text(tr("Language", "介面語言")); Spacer(); LanguageSelector() }
                Toggle(tr("Launch at Login", "登入時開啟 DeskNest"), isOn: Binding(
                    get: { login == .enabled || login == .requiresApproval }, set: updateLogin))
                if login == .requiresApproval {
                    Button(tr("Approve in Login Items…", "前往登入項目允許啟動…")) {
                        SMAppService.openSystemSettingsLoginItems()
                    }
                }
            }
            Section {
                Stepper(value: $seconds, in: Preferences.delayRange, step: 0.5) {
                    HStack {
                        Text(tr("Auto Relax after", "自動放鬆等待時間"))
                        Spacer()
                        Text(String(format: "%.1f", seconds) + tr(" seconds", " 秒")).monospacedDigit()
                    }
                }
                .onChange(of: seconds) { newValue in setDelay(newValue) }
                Text(tr("Moving the pointer restores Observe or Follow. You can toggle Auto Relax in the menu bar.",
                        "移動游標後就會回到觀察或跟隨。可從選單列開關自動放鬆。"))
                    .foregroundStyle(.secondary).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
            Section {
                HStack {
                    Text(tr("Pet preferences", "寵物偏好設定"))
                    Spacer()
                    Button(tr("Reset to Defaults…", "恢復預設值…")) { confirming = true }
                }
            }
        }
        .formStyle(.grouped).frame(width: 474, height: 380)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login = SMAppService.mainApp.status
        }
        .alert(tr("Reset pet preferences?", "恢復寵物預設值？"), isPresented: $confirming) {
            Button(tr("Cancel", "取消"), role: .cancel) {}
            Button(tr("Reset", "恢復"), role: .destructive) { seconds = 5.5; reset() }
        } message: {
            Text(tr("Show the nest in the lower right and reset all pets. Keep the current pet, language and login setting.",
                    "將小窩移回右下角並顯示，重設所有寵物的偏好。保留目前選擇的寵物、語言和登入設定。"))
        }
        .alert(tr("Login setting unavailable", "無法更新登入設定"), isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button(tr("OK", "好")) { error = nil }
        } message: { Text(error ?? "") }
    }
}
