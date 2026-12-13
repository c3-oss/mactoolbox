import SwiftUI

@main
struct MacToolbox: App {
    var body: some Scene {
        Window("MacToolbox", id: "help") {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 14) {
                    Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 76, height: 76)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("MacToolbox Transform").font(.system(size: 29, weight: .bold, design: .rounded))
                        Text("Convert, compress, and resize in Finder.").foregroundStyle(.secondary)
                    }
                }
                GroupBox {
                    VStack(alignment: .leading, spacing: 18) {
                        step(1, "Select your images", "In Finder, right-click one or more images.")
                        step(
                            2, "Choose Quick Actions › MacToolbox Transform",
                            "If the action is hidden, choose More › Customize and enable MacToolbox Transform under Finder extensions."
                        )
                        step(
                            3, "Pick a preset or customize",
                            "Each preset saves a copy in the same folder. Choose Customize to combine format, scale, and quality."
                        )
                    }.padding(14)
                }
                Label(
                    "Processing stays on your Mac. Copies omit location and camera details.", systemImage: "lock.shield"
                )
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }.padding(26).frame(width: 480)
        }.windowResizability(.contentSize)
    }

    private func step(_ n: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "\(n).circle.fill").font(.title2).foregroundStyle(Color.accentColor)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
