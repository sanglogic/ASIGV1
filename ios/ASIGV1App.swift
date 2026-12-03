import SwiftUI
import Darwin

final class DylibController {
    static let shared = DylibController()
    private var handle: UnsafeMutableRawPointer?

    func setEnabled(_ enabled: Bool) {
        if enabled {
            guard handle == nil else { return }
            if let frameworksPath = Bundle.main.privateFrameworksPath {
                let dylibPath = (frameworksPath as NSString).appendingPathComponent("duyphapios.dylib")
                handle = dlopen(dylibPath, RTLD_NOW | RTLD_GLOBAL)
            }
        } else {
            if let currentHandle = handle {
                dlclose(currentHandle)
                handle = nil
            }
        }
    }
}

struct KeyRecord: Codable {
    let code: String
    let status: String
    let expiresAt: Double
    let maxDevices: Int
}

@main
struct ASIGV1App: App {
    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .preferredColorScheme(.dark)
        }
    }
}

struct RootContainerView: View {
    @State private var isUnlocked = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.03, green: 0.05, blue: 0.12), Color(red: 0.01, green: 0.02, blue: 0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if isUnlocked {
                FunctionPanelView()
            } else {
                KeyLoginView(isUnlocked: $isUnlocked)
            }
        }
    }
}

struct KeyLoginView: View {
    @Binding var isUnlocked: Bool
    @State private var inputKey: String = ""
    @State private var errorMessage: String = ""
    @State private var isChecking: Bool = false
    private let keyEndpointURL = "https://sanglogic.github.io/ASIGV1/key.json"

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("ASIGPROV1")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundColor(Color(red: 0.0, green: 0.95, blue: 1.0))
                    .shadow(color: Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.7), radius: 10)
                Text("ad:@ngottansang011")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(red: 1.0, green: 0.0, blue: 0.5))
            }
            .padding(.bottom, 10)

            VStack(alignment: .leading, spacing: 8) {
                Text("NHẬP KEY KÍCH HOẠT")
                    .font(.caption.bold())
                    .foregroundColor(Color(red: 0.0, green: 0.95, blue: 1.0))
                TextField("Nhập key từ web...", text: $inputKey)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .padding(14)
                    .background(Color.black.opacity(0.55))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.6), lineWidth: 1.2)
                    )
                    .foregroundColor(.white)
            }

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.footnote.bold())
                    .foregroundColor(Color(red: 1.0, green: 0.23, blue: 0.36))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button(action: verifyKey) {
                HStack {
                    if isChecking {
                        ProgressView().tint(.black)
                    } else {
                        Text("XÁC NHẬN")
                            .font(.headline.bold())
                            .tracking(1.5)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.0, green: 0.95, blue: 1.0), Color(red: 0.0, green: 0.6, blue: 1.0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundColor(.black)
                .cornerRadius(12)
                .shadow(color: Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.5), radius: 10)
            }
            .disabled(isChecking)
        }
        .padding(24)
        .background(Color(red: 0.06, green: 0.09, blue: 0.18).opacity(0.95))
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.4), lineWidth: 1)
        )
        .padding(.horizontal, 22)
    }

    private func verifyKey() {
        let trimmed = inputKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: keyEndpointURL) else {
            errorMessage = "key sai vui lòng thử lại!"
            return
        }
        isChecking = true
        errorMessage = ""

        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        req.setValue("no-cache, no-store", forHTTPHeaderField: "Cache-Control")
        req.setValue("no-cache", forHTTPHeaderField: "Pragma")

        URLSession.shared.dataTask(with: req) { data, resp, err in
            DispatchQueue.main.async {
                isChecking = false
                if let err = err {
                    errorMessage = "Lỗi mạng: \(err.localizedDescription)"
                    return
                }
                let statusCode = (resp as? HTTPURLResponse)?.statusCode ?? 0
                guard statusCode == 200, let data = data else {
                    errorMessage = "Lỗi tải key.json (HTTP \(statusCode))"
                    return
                }
                guard let list = try? JSONDecoder().decode([KeyRecord].self, from: data) else {
                    errorMessage = "Lỗi định dạng key.json"
                    return
                }
                let nowMs = Date().timeIntervalSince1970 * 1000.0
                guard let matched = list.first(where: {
                    $0.code.caseInsensitiveCompare(trimmed) == .orderedSame
                }) else {
                    errorMessage = "key sai vui lòng thử lại!"
                    return
                }
                guard matched.status == "active" else {
                    errorMessage = "Key không hoạt động (\(matched.status))"
                    return
                }
                guard matched.expiresAt > nowMs else {
                    errorMessage = "Key đã hết hạn"
                    return
                }
                errorMessage = ""
                isUnlocked = true
            }
        }.resume()
    }
}

struct FunctionPanelView: View {
    @State private var luxiPro: Bool = false
    @State private var turve: Bool = false
    @State private var xwsensi: Bool = false

    var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 6) {
                Text("ASIGPROV1")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundColor(Color(red: 0.0, green: 0.95, blue: 1.0))
                    .shadow(color: Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.75), radius: 12)
                Text("ad:@ngottansang011")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(red: 1.0, green: 0.0, blue: 0.5))
            }

            Divider()
                .background(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.35))

            VStack(spacing: 14) {
                NeonSwitchRow(title: "luxi pro", isOn: $luxiPro)
                NeonSwitchRow(title: "turve", isOn: $turve)
                NeonSwitchRow(title: "xwsensi", isOn: $xwsensi)
            }
            .onChange(of: luxiPro) { _ in syncDylibState() }
            .onChange(of: turve) { _ in syncDylibState() }
            .onChange(of: xwsensi) { _ in syncDylibState() }
        }
        .padding(24)
        .background(Color(red: 0.06, green: 0.09, blue: 0.18).opacity(0.95))
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.5), lineWidth: 1.2)
        )
        .padding(.horizontal, 22)
    }

    private func syncDylibState() {
        DylibController.shared.setEnabled(luxiPro || turve || xwsensi)
    }
}

struct NeonSwitchRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color(red: 0.0, green: 0.95, blue: 1.0))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.45))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isOn ? Color(red: 0.0, green: 0.95, blue: 1.0) : Color.white.opacity(0.12),
                    lineWidth: 1
                )
        )
    }
}
